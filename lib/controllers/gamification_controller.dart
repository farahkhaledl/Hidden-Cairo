import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants/cairo_landmark_quests.dart';
import '../core/errors/app_exception.dart';
import '../models/gamification/achievement.dart';
import '../models/gamification/badge.dart';
import '../models/gamification/gamification_event.dart';
import '../models/gamification/monthly_challenge.dart';
import '../models/gamification/streak_info.dart';
import '../models/gamification/xp_progress.dart';
import '../models/location.dart';
import '../repositories/gamification_repository.dart';
import '../services/streak_calculator.dart';
import '../services/xp_calculator.dart';
import 'auth_controller.dart';

/// Owns the signed-in user's XP, level, achievements, badges, monthly
/// challenges, streaks, and 7-landmark exploration state (Member 5).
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
  List<UserMonthlyChallenge> _monthlyChallenges = const [];
  bool _loading = false;
  bool _mutating = false;
  AppException? _loadError;
  String? _loadedFor;
  Future<void>? _inFlightLoad;

  XpSummary? get summary => _summary;
  List<XpTransaction> get transactions => _transactions;
  List<UserAchievement> get achievements => _achievements;
  List<UserBadge> get badges => _badges;
  List<UserMonthlyChallenge> get monthlyChallenges => _monthlyChallenges;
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
      _monthlyChallenges.where((c) => c.canClaim).length;

  /// IDs of the 7 Cairo landmarks discovered by the signed-in user.
  Set<String> get discoveredLandmarkIds => {
        for (final tx in _transactions)
          if (tx.source == XpSource.landmarkDiscovery &&
              tx.referenceId != null &&
              tx.referenceId!.startsWith('landmark:'))
            tx.referenceId!.substring('landmark:'.length),
      };

  /// IDs of the 7 Cairo landmarks whose historical riddle has been solved.
  Set<String> get solvedRiddleIds => {
        for (final tx in _transactions)
          if (tx.source == XpSource.questCompletion &&
              tx.referenceId != null &&
              tx.referenceId!.startsWith('riddle:'))
            tx.referenceId!.substring('riddle:'.length),
      };

  /// IDs of landmarks that have awarded favorite XP.
  Set<String> get rewardedFavoriteIds => {
        for (final tx in _transactions)
          if (tx.source == XpSource.favoriteSaved &&
              tx.referenceId != null &&
              tx.referenceId!.startsWith('favorite:'))
            tx.referenceId!.substring('favorite:'.length),
      };

  bool isLandmarkDiscovered(String locationId) =>
      discoveredLandmarkIds.contains(locationId);

  bool isRiddleSolved(String locationId) =>
      solvedRiddleIds.contains(locationId);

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
        _monthlyChallenges = const [];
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

  /// Loads summary, transactions, achievements, badges, and monthly challenges.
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
        _repo.fetchMonthlyChallenges(uid),
      ]);
      if (_auth.userId != uid) return;
      _summary = results[0] as XpSummary;
      _transactions = results[1] as List<XpTransaction>;
      _achievements = results[2] as List<UserAchievement>;
      _badges = results[3] as List<UserBadge>;
      _monthlyChallenges = results[4] as List<UserMonthlyChallenge>;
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

  /// Awards XP directly and refreshes state.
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
  /// Awards event XP, increments all matching achievements (unlocking linked
  /// badges), advances matching monthly challenges, and refreshes feeds.
  Future<void> trackEvent(GamificationEvent event) async {
    final uid = _requireUserId();
    _mutating = true;
    notifyListeners();
    try {
      final prevXp = _summary?.totalXp ?? 0;
      final updated = await _repo.awardXp(
        userId: uid,
        amount: event.xpAmount,
        source: event.source,
        referenceId: event.referenceId,
        description: event.description,
      );
      // Only advance achievements/challenges when this event wasn't a duplicate
      final isDuplicate =
          _summary != null && updated.totalXp == prevXp && event.xpAmount > 0;
      if (!isDuplicate) {
        for (final code in event.achievementCodes) {
          await _repo.incrementAchievement(uid, code: code);
        }
        await _repo.advanceMonthlyChallenge(uid, type: event.challengeType);
      }
      await _afterMutation();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  /// Playable 7-Landmark action: discovers [location] once for +75 XP.
  Future<bool> discoverLandmark(Location location) async {
    if (isLandmarkDiscovered(location.id)) return false;
    await trackEvent(
      GamificationEvent.landmarkDiscovered(
        landmarkId: location.id,
        landmarkName: location.name,
        xpAmount: CairoLandmarkQuests.discoveryXp,
      ),
    );
    return true;
  }

  /// Playable 7-Landmark action: marks [location]'s riddle solved for +100 XP.
  Future<bool> solveLandmarkRiddle(
    Location location, {
    int xpReward = 100,
  }) async {
    if (isRiddleSolved(location.id)) return false;
    await trackEvent(
      GamificationEvent.landmarkRiddleSolved(
        landmarkId: location.id,
        landmarkName: location.name,
        xpAmount: xpReward,
      ),
    );
    return true;
  }

  /// Playable 7-Landmark action: awards +25 XP the first time [location] is
  /// saved to favorites.
  Future<bool> recordLandmarkFavorited(Location location) async {
    if (rewardedFavoriteIds.contains(location.id)) return false;
    await trackEvent(
      GamificationEvent.landmarkFavorited(
        landmarkId: location.id,
        landmarkName: location.name,
        xpAmount: CairoLandmarkQuests.favoriteXp,
      ),
    );
    return true;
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

  /// Claims a completed monthly challenge reward once.
  Future<void> claimMonthlyChallenge(String challengeId) async {
    final uid = _requireUserId();
    final match = _monthlyChallenges
        .where((c) => c.challenge.id == challengeId)
        .firstOrNull;
    if (match != null) {
      if (match.isClaimed) {
        throw GamificationFailure(
          GamificationFailureKind.challengeAlreadyClaimed,
        );
      }
      if (!match.isCompleted) {
        throw GamificationFailure(
          GamificationFailureKind.challengeNotCompleted,
        );
      }
    }

    _mutating = true;
    notifyListeners();
    try {
      await _repo.claimMonthlyChallenge(uid, challengeId);
      await _afterMutation();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  /// Pins an earned badge to the explorer's profile (pass `null` to unpin).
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
