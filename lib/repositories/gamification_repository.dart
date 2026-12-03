import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_exception.dart';
import '../core/errors/supabase_error_mapper.dart';
import '../models/gamification/achievement.dart';
import '../models/gamification/badge.dart';
import '../models/gamification/daily_challenge.dart';
import '../models/gamification/xp_progress.dart';
import '../services/supabase_service.dart';

/// Data access contract for XP, levels, achievements, badges, daily challenges
/// and streaks (Member 5).
///
/// Production code uses [SupabaseGamificationRepository]; tests and the
/// Testing Home sandbox use [SandboxGamificationStore].
abstract interface class GamificationRepository {
  Future<XpSummary> fetchSummary(String userId);
  Future<List<XpTransaction>> fetchTransactions(String userId, {int limit = 30});
  Future<List<UserAchievement>> fetchAchievements(String userId);
  Future<List<UserBadge>> fetchBadges(String userId);
  Future<List<UserDailyChallenge>> fetchDailyChallenges(String userId);

  Future<XpSummary> awardXp({
    required String userId,
    required int amount,
    required XpSource source,
    String? referenceId,
    String? description,
  });

  Future<XpSummary> recordDailyCheckIn(String userId);

  Future<bool> incrementAchievement(
    String userId, {
    required String code,
    int delta = 1,
  });

  Future<void> advanceDailyChallenge(
    String userId, {
    required DailyChallengeType type,
    int delta = 1,
  });

  Future<XpSummary> claimDailyChallenge(String userId, String challengeId);
  Future<void> pinBadge(String userId, String? badgeId);
}

/// Supabase-backed implementation of [GamificationRepository].
///
/// All mutations execute through `SECURITY DEFINER` RPCs so clients cannot
/// tamper with XP, streaks, or badge ownership directly.
class SupabaseGamificationRepository implements GamificationRepository {
  SupabaseGamificationRepository({SupabaseClient? client})
      : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  SupabaseClient get _db => _clientOverride ?? SupabaseService.instance.client;

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body().timeout(const Duration(seconds: 20));
    } on GamificationFailure {
      rethrow;
    } on PostgrestException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('already claimed')) {
        throw GamificationFailure(
          GamificationFailureKind.challengeAlreadyClaimed,
          debugCode: e.code,
          cause: e,
        );
      }
      if (msg.contains('not completed')) {
        throw GamificationFailure(
          GamificationFailureKind.challengeNotCompleted,
          debugCode: e.code,
          cause: e,
        );
      }
      if (msg.contains('badge not earned')) {
        throw GamificationFailure(
          GamificationFailureKind.badgeNotEarned,
          debugCode: e.code,
          cause: e,
        );
      }
      if (e.code == 'P0002') {
        throw GamificationFailure(
          GamificationFailureKind.notFound,
          debugCode: e.code,
          cause: e,
        );
      }
      throw SupabaseErrorMapper.map(e);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<XpSummary> fetchSummary(String userId) => _guard(() async {
        final row = await _db
            .from('user_gamification')
            .select(
              'user_id, total_xp, weekly_xp, level, current_streak, '
              'longest_streak, last_active_date, pinned_badge_id, updated_at',
            )
            .eq('user_id', userId)
            .maybeSingle();
        if (row == null) return XpSummary.empty(userId);
        return XpSummary.fromMap(row);
      });

  @override
  Future<List<XpTransaction>> fetchTransactions(
    String userId, {
    int limit = 30,
  }) =>
      _guard(() async {
        final rows = await _db
            .from('xp_transactions')
            .select('id, user_id, amount, source, reference_id, description, created_at')
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(limit);
        return [
          for (final r in (rows as List))
            XpTransaction.fromMap(Map<String, dynamic>.from(r as Map)),
        ];
      });

  @override
  Future<List<UserAchievement>> fetchAchievements(String userId) =>
      _guard(() async {
        final catalogRows = await _db
            .from('achievements')
            .select(
              'id, code, title, description, category, icon_key, target_value, xp_reward, sort_order',
            )
            .order('sort_order', ascending: true);

        final progressRows = await _db
            .from('user_achievements')
            .select('achievement_id, progress, unlocked_at')
            .eq('user_id', userId);

        final progressById = <String, Map<String, dynamic>>{
          for (final r in (progressRows as List))
            (r as Map)['achievement_id'] as String: Map<String, dynamic>.from(r),
        };

        return [
          for (final raw in (catalogRows as List))
            () {
              final ach = Achievement.fromMap(Map<String, dynamic>.from(raw as Map));
              final p = progressById[ach.id];
              return UserAchievement(
                achievement: ach,
                progress: (p?['progress'] as num?)?.toInt() ?? 0,
                unlockedAt: p?['unlocked_at'] is String
                    ? DateTime.tryParse(p!['unlocked_at'] as String)?.toLocal()
                    : null,
              );
            }(),
        ];
      });

  @override
  Future<List<UserBadge>> fetchBadges(String userId) => _guard(() async {
        final catalogRows = await _db
            .from('badges')
            .select('id, code, title, description, tier, icon_key, achievement_id, sort_order')
            .order('sort_order', ascending: true);

        final earnedRows = await _db
            .from('user_badges')
            .select('badge_id, earned_at')
            .eq('user_id', userId);

        final summaryRow = await _db
            .from('user_gamification')
            .select('pinned_badge_id')
            .eq('user_id', userId)
            .maybeSingle();
        final pinnedId = summaryRow?['pinned_badge_id'] as String?;

        final earnedById = <String, DateTime>{
          for (final r in (earnedRows as List))
            if ((r as Map)['badge_id'] is String)
              r['badge_id'] as String:
                  DateTime.tryParse(r['earned_at']?.toString() ?? '')?.toLocal() ??
                      DateTime.now(),
        };

        return [
          for (final raw in (catalogRows as List))
            () {
              final badge = GamificationBadge.fromMap(
                Map<String, dynamic>.from(raw as Map),
              );
              return UserBadge(
                badge: badge,
                earnedAt: earnedById[badge.id],
                isPinned: badge.id == pinnedId,
              );
            }(),
        ];
      });

  @override
  Future<List<UserDailyChallenge>> fetchDailyChallenges(String userId) =>
      _guard(() async {
        final today = DateTime.now().toIso8601String().substring(0, 10);
        final challengeRows = await _db
            .from('daily_challenges')
            .select(
              'id, code, title, description, challenge_type, target_value, xp_reward, active_date',
            )
            .eq('active_date', today)
            .order('xp_reward', ascending: false);

        final progressRows = await _db
            .from('user_daily_challenges')
            .select('challenge_id, progress, completed_at, claimed_at')
            .eq('user_id', userId);

        final progressById = <String, Map<String, dynamic>>{
          for (final r in (progressRows as List))
            (r as Map)['challenge_id'] as String: Map<String, dynamic>.from(r),
        };

        return [
          for (final raw in (challengeRows as List))
            () {
              final ch = DailyChallenge.fromMap(Map<String, dynamic>.from(raw as Map));
              final p = progressById[ch.id];
              return UserDailyChallenge(
                challenge: ch,
                progress: (p?['progress'] as num?)?.toInt() ?? 0,
                completedAt: p?['completed_at'] is String
                    ? DateTime.tryParse(p!['completed_at'] as String)?.toLocal()
                    : null,
                claimedAt: p?['claimed_at'] is String
                    ? DateTime.tryParse(p!['claimed_at'] as String)?.toLocal()
                    : null,
              );
            }(),
        ];
      });

  @override
  Future<XpSummary> awardXp({
    required String userId,
    required int amount,
    required XpSource source,
    String? referenceId,
    String? description,
  }) =>
      _guard(() async {
        final res = await _db.rpc(
          'award_xp',
          params: {
            'p_amount': amount,
            'p_source': source.dbValue,
            'p_reference_id': referenceId,
            'p_description': description,
          },
        );
        return XpSummary.fromMap(Map<String, dynamic>.from(res as Map));
      });

  @override
  Future<XpSummary> recordDailyCheckIn(String userId) => _guard(() async {
        final res = await _db.rpc('record_daily_checkin');
        return XpSummary.fromMap(Map<String, dynamic>.from(res as Map));
      });

  @override
  Future<bool> incrementAchievement(
    String userId, {
    required String code,
    int delta = 1,
  }) =>
      _guard(() async {
        final res = await _db.rpc(
          'increment_achievement_progress',
          params: {'p_code': code, 'p_delta': delta},
        );
        return res == true;
      });

  @override
  Future<void> advanceDailyChallenge(
    String userId, {
    required DailyChallengeType type,
    int delta = 1,
  }) =>
      _guard(() async {
        await _db.rpc(
          'advance_daily_challenge',
          params: {'p_challenge_type': type.dbValue, 'p_delta': delta},
        );
      });

  @override
  Future<XpSummary> claimDailyChallenge(String userId, String challengeId) =>
      _guard(() async {
        final res = await _db.rpc(
          'claim_daily_challenge',
          params: {'p_challenge_id': challengeId},
        );
        return XpSummary.fromMap(Map<String, dynamic>.from(res as Map));
      });

  @override
  Future<void> pinBadge(String userId, String? badgeId) => _guard(() async {
        await _db.rpc('pin_badge', params: {'p_badge_id': badgeId});
      });
}

