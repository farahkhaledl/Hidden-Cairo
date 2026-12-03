import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../models/gamification/achievement.dart';
import '../models/gamification/badge.dart';
import '../models/gamification/daily_challenge.dart';
import '../models/gamification/gamification_event.dart';
import '../models/gamification/streak_info.dart';
import '../models/gamification/xp_progress.dart';
import '../repositories/gamification_repository.dart';
import '../services/streak_calculator.dart';
import '../services/xp_calculator.dart';
import 'auth_controller.dart';

/// Owns the signed-in user's XP, level, achievements, badges, daily challenges,
/// and streaks (Member 5).
///
/// ### Public API for Members 2, 3, and 4
/// Access via `context.gamification` (inside widgets) or inject directly:
/// - `trackEvent(GamificationEvent.landmarkDiscovered(...))` (Member 2)
/// - `trackEvent(GamificationEvent.questCompleted(...))` (Member 3)
/// - `trackEvent(GamificationEvent.photoChallengeSubmitted(...))` (Member 3)
/// - `trackEvent(GamificationEvent.storyUnlocked(...))` (Member 4)
/// - `awardXp(...)` for custom XP rewards
/// - `recordDailyCheckIn()` for streak check-ins
class GamificationController extends ChangeNotifier {
  GamificationController({
    required AuthController auth,
    required GamificationRepository repository,
    Future<void> Function()? onDataMutated,
    DateTime Function()? clock,
  })  : _auth = auth,
        _repo = repository,
        _onDataMutated = onDataMutated,
        _clock = clock ?? DateTime.now {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthController _auth;
  final GamificationRepository _repo;
  final Future<void> Function()? _onDataMutated;
  final DateTime Function() _clock;

  XpSummary? _summary;
  List<XpTransaction> _transactions = const [];
  List<UserAchievement> _achievements = const [];
  List<UserBadge> _badges = const [];
  List<UserDailyChallenge> _dailyChallenges = const [];
  bool _loading = false;
  bool _mutating = false;
  AppException? _loadError;
  String? _loadedFor;
  Future<void>? _inFlightLoad;

  XpSummary? get summary => _summary;
  List<XpTransaction> get transactions => _transactions;
  List<UserAchievement> get achievements => _achievements;
  List<UserBadge> get badges => _badges;
  List<UserDailyChallenge> get dailyChallenges => _dailyChallenges;
  bool get isLoading => _loading;
  bool get isMutating => _mutating;
  AppException? get loadError => _loadError;

  LevelInfo get levelInfo => XpCalculator.progressForXp(_summary?.totalXp ?? 0);

  UserBadge? get pinnedBadge =>
      _badges.where((b) => b.isPinned && b.isEarned).firstOrNull;

  int get unlockedAchievementsCount =>
      _achievements.where((a) => a.isUnlocked).length;

  int get earnedBadgesCount => _badges.where((b) => b.isEarned).length;

  int get claimableChallengesCount =>
      _dailyChallenges.where((c) => c.canClaim).length;

  StreakInfo get streakInfo {
    final now = _clock();
    final s = _summary;
    final current = s?.currentStreak ?? 0;
    final longest = s?.longestStreak ?? 0;
    final last = s?.lastActiveDate;
    final today = StreakCalculator.dateOnly(now);
    final checkedInToday =
        last != null && StreakCalculator.dateOnly(last) == today;

    final activeDates = <DateTime>{
      if (last != null) StreakCalculator.dateOnly(last),
      for (final tx in _transactions) StreakCalculator.dateOnly(tx.createdAt),
    };
    // Backfill consecutive active days matching currentStreak if history is shorter.
    if (last != null && current > 0) {
      final anchor = StreakCalculator.dateOnly(last);
      for (var i = 0; i < current && i < 7; i++) {
        activeDates.add(anchor.subtract(Duration(days: i)));
      }
    }

    final effectiveCurrent = StreakCalculator.isStreakBroken(
      currentStreak: current,
      lastActiveDate: last,
      now: now,
    )
        ? 0
        : current;

    return StreakInfo(
      currentStreak: effectiveCurrent,
      longestStreak: longest,
      lastActiveDate: last,
      checkedInToday: checkedInToday,
      atRisk: StreakCalculator.isStreakAtRisk(
        currentStreak: effectiveCurrent,
        lastActiveDate: last,
        now: now,
      ),
      recentDays: StreakCalculator.lastSevenDays(
        now: now,
        activeDates: activeDates,
      ),
      nextMilestone: StreakCalculator.nextMilestone(effectiveCurrent),
    );
  }

  void _onAuthChanged() {
    final user = _auth.isSignedIn ? _auth.user : null;
    if (user == null) {
      if (_summary != null ||
          _loadedFor != null ||
          _achievements.isNotEmpty ||
          _badges.isNotEmpty) {
        _summary = null;
        _transactions = const [];
        _achievements = const [];
        _badges = const [];
        _dailyChallenges = const [];
        _loadedFor = null;
        _loadError = null;
        notifyListeners();
      }
      return;
    }
    if (_loadedFor != user.id) {
      _loadedFor = user.id;
      unawaited(load());
    }
  }

  String _requireUserId() {
    final uid = _auth.userId;
    if (uid == null) {
      throw GamificationFailure(GamificationFailureKind.unauthenticated);
    }
    return uid;
  }

  /// Loads summary, transactions, achievements, badges, and daily challenges.
  Future<void> load() {
    final running = _inFlightLoad;
    if (running != null) return running;
    final f = _load();
    _inFlightLoad = f;
    return f.whenComplete(() {
      if (identical(_inFlightLoad, f)) _inFlightLoad = null;
    });
  }

  Future<void> _load() async {
    final uid = _auth.userId;
    if (uid == null) return;
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      final results = await Future.wait<Object>([
        _repo.fetchSummary(uid),
        _repo.fetchTransactions(uid),
        _repo.fetchAchievements(uid),
        _repo.fetchBadges(uid),
        _repo.fetchDailyChallenges(uid),
      ]);
      if (_auth.userId != uid) return; // ignore stale load after sign-out
      _summary = results[0] as XpSummary;
      _transactions = results[1] as List<XpTransaction>;
      _achievements = results[2] as List<UserAchievement>;
      _badges = results[3] as List<UserBadge>;
      _dailyChallenges = results[4] as List<UserDailyChallenge>;
    } on AppException catch (e) {
      _loadError = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _afterMutation() async {
    await _load();
    await _onDataMutated?.call();
  }

  /// Awards XP directly and refreshes state (plus triggers notifications/leaderboard sync).
  Future<void> awardXp({
    required int amount,
    required XpSource source,
    String? referenceId,
    String? description,
  }) async {
    final uid = _requireUserId();
    final safeAmount = XpCalculator.clampAwardAmount(amount);
    if (safeAmount <= 0) return;

    _mutating = true;
    notifyListeners();
    try {
      await _repo.awardXp(
        userId: uid,
        amount: safeAmount,
        source: source,
        referenceId: referenceId,
        description: description,
      );
      await _afterMutation();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  /// Single-call integration pipeline for Members 2, 3, and 4.
  ///
  /// Awards event XP, increments matching achievement progress (and auto-unlocks
  /// linked badges), advances matching daily challenges, and refreshes feeds.
  Future<void> trackEvent(GamificationEvent event) async {
    final uid = _requireUserId();
    _mutating = true;
    notifyListeners();
    try {
      await _repo.awardXp(
        userId: uid,
        amount: event.xpAmount,
        source: event.source,
        referenceId: event.referenceId,
        description: event.description,
      );
      await _repo.incrementAchievement(uid, code: event.achievementCode);
      await _repo.advanceDailyChallenge(uid, type: event.challengeType);
      await _afterMutation();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  /// Records today's explorer check-in, updating streak and awarding daily XP.
  Future<void> recordDailyCheckIn() async {
    final uid = _requireUserId();
    _mutating = true;
    notifyListeners();
    try {
      await _repo.recordDailyCheckIn(uid);
      await _afterMutation();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  /// Claims a completed daily challenge reward once.
  /// Throws [GamificationFailure] if not completed or already claimed.
  Future<void> claimDailyChallenge(String challengeId) async {
    final uid = _requireUserId();
    final match = _dailyChallenges
        .where((c) => c.challenge.id == challengeId)
        .firstOrNull;
    if (match != null) {
      if (match.isClaimed) {
        throw GamificationFailure(GamificationFailureKind.challengeAlreadyClaimed);
      }
      if (!match.isCompleted) {
        throw GamificationFailure(GamificationFailureKind.challengeNotCompleted);
      }
    }

    _mutating = true;
    notifyListeners();
    try {
      await _repo.claimDailyChallenge(uid, challengeId);
      await _afterMutation();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  /// Pins an earned badge to the explorer's profile (pass `null` to unpin).
  /// Throws [GamificationFailure] if the badge has not been earned yet.
  Future<void> pinBadge(String? badgeId) async {
    final uid = _requireUserId();
    if (badgeId != null) {
      final badge = _badges.where((b) => b.badge.id == badgeId).firstOrNull;
      if (badge != null && !badge.isEarned) {
        throw GamificationFailure(GamificationFailureKind.badgeNotEarned);
      }
    }

    _mutating = true;
    notifyListeners();
    try {
      await _repo.pinBadge(uid, badgeId);
      await _afterMutation();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}

