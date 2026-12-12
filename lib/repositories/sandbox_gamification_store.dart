import 'dart:math' as math;

import '../core/errors/app_exception.dart';
import '../models/gamification/achievement.dart';
import '../models/gamification/app_notification.dart';
import '../models/gamification/badge.dart';
import '../models/gamification/leaderboard_entry.dart';
import '../models/gamification/monthly_challenge.dart';
import '../models/gamification/xp_progress.dart';
import '../services/streak_calculator.dart';
import '../services/xp_calculator.dart';
import 'gamification_repository.dart';
import 'leaderboard_repository.dart';
import 'notification_repository.dart';

/// Data-source mode used by the switchable repository wrappers.
enum GamificationDataMode { live, sandbox }

/// Self-contained in-memory store mirroring the Postgres Member 5 RPCs and
/// tailored specifically to Hidden Cairo's 7 real landmarks.
class SandboxGamificationStore
    implements
        GamificationRepository,
        LeaderboardRepository,
        NotificationRepository {
  SandboxGamificationStore({
    this.seedDemoUser = true,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    reset();
  }

  final bool seedDemoUser;
  final DateTime Function() _clock;

  int _idSeq = 0;
  String _nextId(String prefix) => '$prefix-${++_idSeq}';

  late List<Achievement> _achievementCatalog;
  late List<GamificationBadge> _badgeCatalog;
  late List<MonthlyChallenge> _challengeCatalog;

  final Map<String, XpSummary> _summaries = {};
  final Map<String, List<XpTransaction>> _transactions = {};
  final Map<String, Set<String>> _seenRefs = {};
  final Map<String, Map<String, ({int progress, DateTime? unlockedAt})>>
  _userAchievements = {};
  final Map<String, Map<String, DateTime>> _userBadges = {};
  final Map<
    String,
    Map<String, ({int progress, DateTime? completedAt, DateTime? claimedAt})>
  >
  _userChallenges = {};
  final Map<String, List<AppNotification>> _notifications = {};

  /// Fellow Cairo explorers shown on the leaderboard alongside the player.
  final List<
    ({String id, String name, int totalXp, int weeklyXp, String? badge})
  >
  _peerExplorers = const [
    (
      id: 'peer-1',
      name: '@cairo_chronicler',
      totalXp: 1180,
      weeklyXp: 360,
      badge: 'keeper_of_cairo',
    ),
    (
      id: 'peer-2',
      name: '@nile_scout',
      totalXp: 790,
      weeklyXp: 265,
      badge: 'citadel_strategist',
    ),
    (
      id: 'peer-3',
      name: '@al_muizz_walker',
      totalXp: 510,
      weeklyXp: 190,
      badge: 'mamluk_mason',
    ),
    (
      id: 'peer-4',
      name: '@zamalek_nomad',
      totalXp: 270,
      weeklyXp: 95,
      badge: 'muizz_wanderer',
    ),
    (
      id: 'peer-5',
      name: '@bab_zuweila',
      totalXp: 125,
      weeklyXp: 50,
      badge: 'bab_zuweila_sentry',
    ),
  ];

  /// Resets all store state back to the curated 7-landmark Cairo catalog.
  void reset() {
    _idSeq = 0;
    _summaries.clear();
    _transactions.clear();
    _seenRefs.clear();
    _userAchievements.clear();
    _userBadges.clear();
    _userChallenges.clear();
    _notifications.clear();

    final monthStart = MonthlyChallenge.monthStart(_clock());

    _achievementCatalog = const [
      Achievement(
        id: 'ach-1',
        code: 'first_footsteps',
        title: 'First Footsteps',
        description:
            'Check in at your first Historic Cairo landmark on the map.',
        category: AchievementCategory.exploration,
        iconKey: 'compass',
        targetValue: 1,
        xpReward: 50,
        sortOrder: 1,
      ),
      Achievement(
        id: 'ach-2',
        code: 'trail_of_three',
        title: 'Trail of Three',
        description: 'Discover 3 of the 7 featured Historic Cairo landmarks.',
        category: AchievementCategory.exploration,
        iconKey: 'compass',
        targetValue: 3,
        xpReward: 120,
        sortOrder: 2,
      ),
      Achievement(
        id: 'ach-3',
        code: 'sacred_sanctuaries',
        title: 'Five Pillars of Heritage',
        description: 'Discover 5 Historic Cairo landmarks across the city.',
        category: AchievementCategory.exploration,
        iconKey: 'scroll',
        targetValue: 5,
        xpReward: 180,
        sortOrder: 3,
      ),
      Achievement(
        id: 'ach-4',
        code: 'conqueror_of_seven',
        title: 'Conqueror of the Seven',
        description:
            'Discover all 7 featured landmarks: Sultan Hassan, Citadel, Al-Muizz, Bab Zuweila, Al-Azhar, Ibn Tulun & Al-Rifa\'i.',
        category: AchievementCategory.exploration,
        iconKey: 'crown',
        targetValue: 7,
        xpReward: 350,
        sortOrder: 4,
      ),
      Achievement(
        id: 'ach-5',
        code: 'chronicles_scholar',
        title: 'Chronicles Scholar',
        description: 'Solve 3 Historical Riddles at Cairo landmarks.',
        category: AchievementCategory.quests,
        iconKey: 'key',
        targetValue: 3,
        xpReward: 150,
        sortOrder: 5,
      ),
      Achievement(
        id: 'ach-6',
        code: 'grand_historian',
        title: 'Grand Historian',
        description:
            'Solve all 7 Historical Landmark Riddles across Old Cairo.',
        category: AchievementCategory.quests,
        iconKey: 'scroll',
        targetValue: 7,
        xpReward: 300,
        sortOrder: 6,
      ),
      Achievement(
        id: 'ach-7',
        code: 'cairo_curator',
        title: 'Cairo Curator',
        description: 'Save 3 favorite landmarks to your Explorer’s Atlas.',
        category: AchievementCategory.social,
        iconKey: 'medal',
        targetValue: 3,
        xpReward: 100,
        sortOrder: 7,
      ),
      Achievement(
        id: 'ach-8',
        code: 'lens_of_cairo',
        title: 'Lens of Cairo',
        description: 'Submit 3 verified photo challenges in Old Cairo.',
        category: AchievementCategory.photos,
        iconKey: 'camera',
        targetValue: 3,
        xpReward: 120,
        sortOrder: 8,
      ),
      Achievement(
        id: 'ach-9',
        code: 'week_wanderer',
        title: 'Seven Nights',
        description:
            'Keep an active exploration streak for 7 consecutive days.',
        category: AchievementCategory.streaks,
        iconKey: 'flame',
        targetValue: 7,
        xpReward: 200,
        sortOrder: 9,
      ),
    ];

    _badgeCatalog = const [
      GamificationBadge(
        id: 'badge-1',
        code: 'bab_zuweila_sentry',
        title: 'Gatekeeper of Zuweila',
        description: 'Stepped through the gates of your first Cairo landmark.',
        tier: BadgeTier.bronze,
        iconKey: 'compass',
        achievementId: 'ach-1',
        sortOrder: 1,
      ),
      GamificationBadge(
        id: 'badge-2',
        code: 'muizz_wanderer',
        title: 'Al-Muizz Wanderer',
        description:
            'Uncovered 3 historic landmarks along Cairo’s heritage spine.',
        tier: BadgeTier.silver,
        iconKey: 'compass',
        achievementId: 'ach-2',
        sortOrder: 2,
      ),
      GamificationBadge(
        id: 'badge-3',
        code: 'mamluk_mason',
        title: 'Master of Minarets',
        description: 'Explored 5 architectural wonders of Historic Cairo.',
        tier: BadgeTier.gold,
        iconKey: 'scroll',
        achievementId: 'ach-3',
        sortOrder: 3,
      ),
      GamificationBadge(
        id: 'badge-4',
        code: 'keeper_of_cairo',
        title: 'Keeper of Hidden Cairo',
        description: 'Conquered all 7 featured landmarks on the Cairo map.',
        tier: BadgeTier.royal,
        iconKey: 'crown',
        achievementId: 'ach-4',
        sortOrder: 4,
      ),
      GamificationBadge(
        id: 'badge-5',
        code: 'azhar_scholar',
        title: 'Scholar of Al-Azhar',
        description: 'Solved 3 historical riddles with wisdom and precision.',
        tier: BadgeTier.silver,
        iconKey: 'key',
        achievementId: 'ach-5',
        sortOrder: 5,
      ),
      GamificationBadge(
        id: 'badge-6',
        code: 'citadel_strategist',
        title: 'Saladin’s Strategist',
        description: 'Mastered all 7 historical riddles across Old Cairo.',
        tier: BadgeTier.gold,
        iconKey: 'scroll',
        achievementId: 'ach-6',
        sortOrder: 6,
      ),
      GamificationBadge(
        id: 'badge-7',
        code: 'tulun_guardian',
        title: 'Guardian of Ibn Tulun',
        description: 'Curated 3 treasured Cairo landmarks in your collection.',
        tier: BadgeTier.bronze,
        iconKey: 'medal',
        achievementId: 'ach-7',
        sortOrder: 7,
      ),
      GamificationBadge(
        id: 'badge-8',
        code: 'sphinx_eye',
        title: 'Eye of the Sphinx',
        description: 'Captured Cairo’s hidden architectural details.',
        tier: BadgeTier.gold,
        iconKey: 'camera',
        achievementId: 'ach-8',
        sortOrder: 8,
      ),
      GamificationBadge(
        id: 'badge-9',
        code: 'eternal_flame',
        title: 'Eternal Flame',
        description: 'Maintained a 7-day Cairo exploration streak.',
        tier: BadgeTier.royal,
        iconKey: 'flame',
        achievementId: 'ach-9',
        sortOrder: 9,
      ),
    ];

    _challengeCatalog = [
      MonthlyChallenge(
        id: 'mc-1',
        code: 'monthly_discover_4',
        title: 'Fatimid & Mamluk Expedition',
        description: 'Discover 4 of the 7 Historic Cairo landmarks this month.',
        type: MonthlyChallengeType.discoverLandmarks,
        targetValue: 4,
        xpReward: 200,
        activeMonth: monthStart,
      ),
      MonthlyChallenge(
        id: 'mc-2',
        code: 'monthly_riddles_3',
        title: 'Whispers of the Minarets',
        description: 'Solve 3 Historical Landmark Riddles this month.',
        type: MonthlyChallengeType.completeQuests,
        targetValue: 3,
        xpReward: 180,
        activeMonth: monthStart,
      ),
      MonthlyChallenge(
        id: 'mc-3',
        code: 'monthly_conquer_7',
        title: 'Grand Tour of the Seven',
        description: 'Check in at all 7 featured Cairo landmarks this month.',
        type: MonthlyChallengeType.discoverLandmarks,
        targetValue: 7,
        xpReward: 400,
        activeMonth: monthStart,
      ),
      MonthlyChallenge(
        id: 'mc-4',
        code: 'monthly_favorites_3',
        title: 'Explorer’s Atlas',
        description: 'Save 3 favorite landmarks to your Cairo list this month.',
        type: MonthlyChallengeType.saveFavorites,
        targetValue: 3,
        xpReward: 120,
        activeMonth: monthStart,
      ),
    ];
  }

  XpSummary _ensureUser(String userId) {
    final existing = _summaries[userId];
    if (existing != null) return existing;

    final now = _clock();
    if (!seedDemoUser) {
      final fresh = XpSummary.empty(userId);
      _summaries[userId] = fresh;
      return fresh;
    }

    // Seed starter progress when explicitly using Sandbox Demo mode.
    final yesterday = StreakCalculator.dateOnly(
      now,
    ).subtract(const Duration(days: 1));
    final seeded = XpSummary(
      userId: userId,
      totalXp: 225,
      weeklyXp: 150,
      level: XpCalculator.levelForXp(225),
      currentStreak: 2,
      longestStreak: 5,
      lastActiveDate: yesterday,
      pinnedBadgeId: 'badge-1',
      updatedAt: now,
    );
    _summaries[userId] = seeded;
    _seenRefs[userId] = {
      'landmark_discovery::landmark:bab_zuweila',
      'quest_completion::riddle:bab_zuweila',
    };
    _transactions[userId] = [
      XpTransaction(
        id: _nextId('tx'),
        userId: userId,
        amount: 100,
        source: XpSource.questCompletion,
        referenceId: 'riddle:bab_zuweila',
        description: 'Solved riddle at Bab Zuweila',
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
      XpTransaction(
        id: _nextId('tx'),
        userId: userId,
        amount: 75,
        source: XpSource.landmarkDiscovery,
        referenceId: 'landmark:bab_zuweila',
        description: 'Discovered Bab Zuweila',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      XpTransaction(
        id: _nextId('tx'),
        userId: userId,
        amount: 50,
        source: XpSource.achievementBonus,
        referenceId: 'achievement:first_footsteps',
        description: 'Unlocked achievement: First Footsteps',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
    _userAchievements[userId] = {
      'ach-1': (progress: 1, unlockedAt: now.subtract(const Duration(days: 1))),
      'ach-2': (progress: 1, unlockedAt: null),
      'ach-5': (progress: 1, unlockedAt: null),
    };
    _userBadges[userId] = {'badge-1': now.subtract(const Duration(days: 1))};
    _userChallenges[userId] = {
      'mc-1': (progress: 1, completedAt: null, claimedAt: null),
      'mc-2': (progress: 1, completedAt: null, claimedAt: null),
      'mc-3': (progress: 1, completedAt: null, claimedAt: null),
    };
    _notifications[userId] = [
      AppNotification(
        id: _nextId('notif'),
        userId: userId,
        type: NotificationType.badgeEarned,
        title: 'Badge Earned: Gatekeeper of Zuweila',
        body: 'Stepped through the gates of your first Cairo landmark.',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      AppNotification(
        id: _nextId('notif'),
        userId: userId,
        type: NotificationType.levelUp,
        title: 'Level 2 Reached!',
        body: 'Keep exploring Historic Cairo to reach Level 3.',
        isRead: true,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
    return seeded;
  }

  void _addNotification(
    String userId, {
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic> payload = const {},
  }) {
    final list = _notifications.putIfAbsent(userId, () => []);
    list.insert(
      0,
      AppNotification(
        id: _nextId('notif'),
        userId: userId,
        type: type,
        title: title,
        body: body,
        payload: payload,
        isRead: false,
        createdAt: _clock(),
      ),
    );
  }

  @override
  Future<XpSummary> fetchSummary(String userId) async => _ensureUser(userId);

  @override
  Future<List<XpTransaction>> fetchTransactions(
    String userId, {
    int limit = 50,
  }) async {
    _ensureUser(userId);
    final list = _transactions[userId] ?? const [];
    return List<XpTransaction>.unmodifiable(list.take(limit));
  }

  @override
  Future<List<UserAchievement>> fetchAchievements(String userId) async {
    _ensureUser(userId);
    final prog = _userAchievements[userId] ?? const {};
    return [
      for (final a in _achievementCatalog)
        UserAchievement(
          achievement: a,
          progress: prog[a.id]?.progress ?? 0,
          unlockedAt: prog[a.id]?.unlockedAt,
        ),
    ];
  }

  @override
  Future<List<UserBadge>> fetchBadges(String userId) async {
    final summary = _ensureUser(userId);
    final earned = _userBadges[userId] ?? const {};
    return [
      for (final b in _badgeCatalog)
        UserBadge(
          badge: b,
          earnedAt: earned[b.id],
          isPinned: summary.pinnedBadgeId == b.id,
        ),
    ];
  }

  @override
  Future<List<UserMonthlyChallenge>> fetchMonthlyChallenges(
    String userId,
  ) async {
    _ensureUser(userId);
    final prog = _userChallenges[userId] ?? const {};
    return [
      for (final c in _challengeCatalog)
        UserMonthlyChallenge(
          challenge: c,
          progress: prog[c.id]?.progress ?? 0,
          completedAt: prog[c.id]?.completedAt,
          claimedAt: prog[c.id]?.claimedAt,
        ),
    ];
  }

  @override
  Future<XpSummary> awardXp({
    required String userId,
    required int amount,
    required XpSource source,
    String? referenceId,
    String? description,
  }) async {
    var summary = _ensureUser(userId);
    final clamped = XpCalculator.clampAwardAmount(amount);
    if (clamped <= 0) return summary;

    if (referenceId != null) {
      final key = '${source.dbValue}::$referenceId';
      final refs = _seenRefs.putIfAbsent(userId, () => <String>{});
      if (!refs.add(key)) return summary;
    }

    final oldLevel = summary.level;
    final newTotal = summary.totalXp + clamped;
    final newWeekly = summary.weeklyXp + clamped;
    final newLevel = XpCalculator.levelForXp(newTotal);

    summary = summary.copyWith(
      totalXp: newTotal,
      weeklyXp: newWeekly,
      level: newLevel,
      updatedAt: _clock(),
    );
    _summaries[userId] = summary;

    _transactions
        .putIfAbsent(userId, () => [])
        .insert(
          0,
          XpTransaction(
            id: _nextId('tx'),
            userId: userId,
            amount: clamped,
            source: source,
            referenceId: referenceId,
            description: description,
            createdAt: _clock(),
          ),
        );

    if (newLevel > oldLevel) {
      _addNotification(
        userId,
        type: NotificationType.levelUp,
        title: 'Level $newLevel Reached!',
        body: 'You are now a ${XpCalculator.titleForLevel(newLevel)}.',
        payload: {'level': newLevel},
      );
    }

    return summary;
  }

  @override
  Future<XpSummary> recordDailyCheckIn(String userId) async {
    var summary = _ensureUser(userId);
    final now = _clock();
    final eval = StreakCalculator.evaluateCheckIn(
      currentStreak: summary.currentStreak,
      longestStreak: summary.longestStreak,
      lastActiveDate: summary.lastActiveDate,
      now: now,
    );
    if (eval.alreadyCheckedInToday) return summary;

    summary = summary.copyWith(
      currentStreak: eval.newStreak,
      longestStreak: eval.newLongestStreak,
      lastActiveDate: StreakCalculator.dateOnly(now),
      updatedAt: now,
    );
    _summaries[userId] = summary;

    final todayKey = StreakCalculator.dateOnly(now).toIso8601String();
    summary = await awardXp(
      userId: userId,
      amount: 15,
      source: XpSource.dailyCheckIn,
      referenceId: 'checkin:$todayKey',
      description: 'Daily Explorer Check-In',
    );

    // Advance the 7-day streak achievement automatically
    await incrementAchievement(userId, code: 'week_wanderer');

    if (eval.milestoneReached != null) {
      final m = eval.milestoneReached!;
      summary = await awardXp(
        userId: userId,
        amount: m * 10,
        source: XpSource.streakBonus,
        referenceId: 'streak_milestone:$m:$todayKey',
        description: '$m-Day Streak Milestone!',
      );
      _addNotification(
        userId,
        type: NotificationType.streakMilestone,
        title: '$m-Day Streak!',
        body: 'You explored Cairo $m days in a row.',
        payload: {'streak': m},
      );
    }

    return summary;
  }

  @override
  Future<bool> incrementAchievement(
    String userId, {
    required String code,
    int delta = 1,
  }) async {
    _ensureUser(userId);
    if (delta <= 0) return false;
    final ach = _achievementCatalog.where((a) => a.code == code).firstOrNull;
    if (ach == null) return false;

    final userMap = _userAchievements.putIfAbsent(userId, () => {});
    final prev = userMap[ach.id] ?? (progress: 0, unlockedAt: null);
    final nextProg = math.min(ach.targetValue, prev.progress + delta);
    final newlyUnlocked =
        prev.unlockedAt == null && nextProg >= ach.targetValue;
    final unlockedAt = newlyUnlocked ? _clock() : prev.unlockedAt;

    userMap[ach.id] = (progress: nextProg, unlockedAt: unlockedAt);

    if (newlyUnlocked) {
      if (ach.xpReward > 0) {
        await awardXp(
          userId: userId,
          amount: ach.xpReward,
          source: XpSource.achievementBonus,
          referenceId: 'achievement:${ach.code}',
          description: 'Unlocked achievement: ${ach.title}',
        );
      }
      _addNotification(
        userId,
        type: NotificationType.achievementUnlocked,
        title: 'Achievement Unlocked: ${ach.title}',
        body: ach.description,
        payload: {'achievement_code': ach.code},
      );
      for (final badge in _badgeCatalog.where(
        (b) => b.achievementId == ach.id,
      )) {
        final earned = _userBadges.putIfAbsent(userId, () => {});
        if (!earned.containsKey(badge.id)) {
          earned[badge.id] = _clock();
          _addNotification(
            userId,
            type: NotificationType.badgeEarned,
            title: 'Badge Earned: ${badge.title}',
            body: badge.description,
            payload: {'badge_code': badge.code},
          );
        }
      }
    }
    return newlyUnlocked;
  }

  @override
  Future<void> advanceMonthlyChallenge(
    String userId, {
    required MonthlyChallengeType type,
    int delta = 1,
  }) async {
    _ensureUser(userId);
    if (delta <= 0) return;
    final map = _userChallenges.putIfAbsent(userId, () => {});
    for (final c in _challengeCatalog.where((mc) => mc.type == type)) {
      final prev =
          map[c.id] ?? (progress: 0, completedAt: null, claimedAt: null);
      final nextProg = math.min(c.targetValue, prev.progress + delta);
      final newlyCompleted =
          prev.completedAt == null && nextProg >= c.targetValue;
      map[c.id] = (
        progress: nextProg,
        completedAt: newlyCompleted ? _clock() : prev.completedAt,
        claimedAt: prev.claimedAt,
      );
      if (newlyCompleted) {
        _addNotification(
          userId,
          type: NotificationType.monthlyChallenge,
          title: 'Monthly Challenge Complete!',
          body: 'Claim your +${c.xpReward} XP reward for ${c.title}.',
          payload: {'challenge_id': c.id},
        );
      }
    }
  }

  @override
  Future<XpSummary> claimMonthlyChallenge(
    String userId,
    String challengeId,
  ) async {
    _ensureUser(userId);
    final ch = _challengeCatalog.where((c) => c.id == challengeId).firstOrNull;
    if (ch == null) {
      throw GamificationFailure(GamificationFailureKind.notFound);
    }
    final map = _userChallenges.putIfAbsent(userId, () => {});
    final cur = map[challengeId];
    if (cur == null ||
        (cur.completedAt == null && cur.progress < ch.targetValue)) {
      throw GamificationFailure(GamificationFailureKind.challengeNotCompleted);
    }
    if (cur.claimedAt != null) {
      throw GamificationFailure(
        GamificationFailureKind.challengeAlreadyClaimed,
      );
    }
    map[challengeId] = (
      progress: cur.progress,
      completedAt: cur.completedAt ?? _clock(),
      claimedAt: _clock(),
    );
    return awardXp(
      userId: userId,
      amount: ch.xpReward,
      source: XpSource.monthlyChallenge,
      referenceId: 'monthly_challenge:${ch.id}',
      description: 'Completed monthly challenge: ${ch.title}',
    );
  }

  @override
  Future<void> pinBadge(String userId, String? badgeId) async {
    final summary = _ensureUser(userId);
    if (badgeId != null) {
      final earned = _userBadges[userId] ?? const {};
      if (!earned.containsKey(badgeId)) {
        throw GamificationFailure(GamificationFailureKind.badgeNotEarned);
      }
    }
    _summaries[userId] = summary.copyWith(
      pinnedBadgeId: badgeId,
      clearPinnedBadge: badgeId == null,
      updatedAt: _clock(),
    );
  }

  @override
  Future<List<LeaderboardEntry>> fetchLeaderboard({
    required LeaderboardPeriod period,
    required String currentUserId,
    int limit = 50,
  }) async {
    final me = _ensureUser(currentUserId);
    final myBadgeCode =
        _badgeCatalog.where((b) => b.id == me.pinnedBadgeId).firstOrNull?.code;

    final raw = <
      ({
        String userId,
        String displayName,
        int xp,
        int level,
        String? badgeCode,
        bool isMe,
      })
    >[
      (
        userId: currentUserId,
        displayName: '@you',
        xp: period == LeaderboardPeriod.weekly ? me.weeklyXp : me.totalXp,
        level: me.level,
        badgeCode: myBadgeCode,
        isMe: true,
      ),
      for (final p in _peerExplorers)
        (
          userId: p.id,
          displayName: p.name,
          xp: period == LeaderboardPeriod.weekly ? p.weeklyXp : p.totalXp,
          level: XpCalculator.levelForXp(p.totalXp),
          badgeCode: p.badge,
          isMe: false,
        ),
    ];

    raw.sort((a, b) {
      final byXp = b.xp.compareTo(a.xp);
      if (byXp != 0) return byXp;
      return b.level.compareTo(a.level);
    });

    return [
      for (var i = 0; i < math.min(limit, raw.length); i++)
        LeaderboardEntry(
          rank: i + 1,
          userId: raw[i].userId,
          displayName: raw[i].displayName,
          xp: raw[i].xp,
          level: raw[i].level,
          pinnedBadgeCode: raw[i].badgeCode,
          isCurrentUser: raw[i].isMe,
        ),
    ];
  }

  @override
  Future<List<AppNotification>> fetchNotifications(
    String userId, {
    int limit = 50,
  }) async {
    _ensureUser(userId);
    final list = _notifications[userId] ?? const [];
    return List<AppNotification>.unmodifiable(list.take(limit));
  }

  @override
  Future<AppNotification> createNotification(
    String userId, {
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic> payload = const {},
  }) async {
    _ensureUser(userId);
    _addNotification(
      userId,
      type: type,
      title: title,
      body: body,
      payload: payload,
    );
    return _notifications[userId]!.first;
  }

  @override
  Future<void> markAsRead(String userId, String notificationId) async {
    final list = _notifications[userId];
    if (list == null) return;
    for (var i = 0; i < list.length; i++) {
      if (list[i].id == notificationId) {
        list[i] = list[i].copyWith(isRead: true);
      }
    }
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    final list = _notifications[userId];
    if (list == null) return;
    for (var i = 0; i < list.length; i++) {
      list[i] = list[i].copyWith(isRead: true);
    }
  }

  @override
  Future<void> deleteNotification(String userId, String notificationId) async {
    _notifications[userId]?.removeWhere((n) => n.id == notificationId);
  }
}

/// Coordinates Live Supabase vs. Local Sandbox mode, plus automatic graceful
/// fallback to [localFallback] when the remote Supabase database does not yet
/// have the Member 5 SQL migration applied (so the game is 100% playable
/// immediately out of the box!).
class GamificationDataModeHolder {
  GamificationDataModeHolder({
    GamificationDataMode initial = GamificationDataMode.live,
    SandboxGamificationStore? sandbox,
    SandboxGamificationStore? localFallback,
  }) : mode = initial,
       sandbox = sandbox ?? SandboxGamificationStore(seedDemoUser: true),
       localFallback =
           localFallback ?? SandboxGamificationStore(seedDemoUser: false);

  GamificationDataMode mode;
  final SandboxGamificationStore sandbox;

  /// Clean 0-XP store used automatically if Live Supabase tables aren't
  /// migrated yet.
  final SandboxGamificationStore localFallback;

  bool usingFallback = false;

  bool get isSandbox => mode == GamificationDataMode.sandbox;
}

class SwitchableGamificationRepository implements GamificationRepository {
  SwitchableGamificationRepository({required this.live, required this.holder});

  final GamificationRepository live;
  final GamificationDataModeHolder holder;

  Future<T> _run<T>(
    Future<T> Function(GamificationRepository repo) call,
  ) async {
    if (holder.isSandbox) return call(holder.sandbox);
    if (holder.usingFallback) return call(holder.localFallback);
    try {
      return await call(live);
    } on GamificationFailure {
      rethrow;
    } catch (_) {
      holder.usingFallback = true;
      return call(holder.localFallback);
    }
  }

  @override
  Future<XpSummary> fetchSummary(String userId) =>
      _run((r) => r.fetchSummary(userId));

  @override
  Future<List<XpTransaction>> fetchTransactions(
    String userId, {
    int limit = 50,
  }) => _run((r) => r.fetchTransactions(userId, limit: limit));

  @override
  Future<List<UserAchievement>> fetchAchievements(String userId) =>
      _run((r) => r.fetchAchievements(userId));

  @override
  Future<List<UserBadge>> fetchBadges(String userId) =>
      _run((r) => r.fetchBadges(userId));

  @override
  Future<List<UserMonthlyChallenge>> fetchMonthlyChallenges(String userId) =>
      _run((r) => r.fetchMonthlyChallenges(userId));

  @override
  Future<XpSummary> awardXp({
    required String userId,
    required int amount,
    required XpSource source,
    String? referenceId,
    String? description,
  }) => _run(
    (r) => r.awardXp(
      userId: userId,
      amount: amount,
      source: source,
      referenceId: referenceId,
      description: description,
    ),
  );

  @override
  Future<XpSummary> recordDailyCheckIn(String userId) =>
      _run((r) => r.recordDailyCheckIn(userId));

  @override
  Future<bool> incrementAchievement(
    String userId, {
    required String code,
    int delta = 1,
  }) => _run((r) => r.incrementAchievement(userId, code: code, delta: delta));

  @override
  Future<void> advanceMonthlyChallenge(
    String userId, {
    required MonthlyChallengeType type,
    int delta = 1,
  }) =>
      _run((r) => r.advanceMonthlyChallenge(userId, type: type, delta: delta));

  @override
  Future<XpSummary> claimMonthlyChallenge(String userId, String challengeId) =>
      _run((r) => r.claimMonthlyChallenge(userId, challengeId));

  @override
  Future<void> pinBadge(String userId, String? badgeId) =>
      _run((r) => r.pinBadge(userId, badgeId));
}

class SwitchableLeaderboardRepository implements LeaderboardRepository {
  SwitchableLeaderboardRepository({required this.live, required this.holder});

  final LeaderboardRepository live;
  final GamificationDataModeHolder holder;

  @override
  Future<List<LeaderboardEntry>> fetchLeaderboard({
    required LeaderboardPeriod period,
    required String currentUserId,
    int limit = 50,
  }) async {
    if (holder.isSandbox) {
      return holder.sandbox.fetchLeaderboard(
        period: period,
        currentUserId: currentUserId,
        limit: limit,
      );
    }
    if (holder.usingFallback) {
      return holder.localFallback.fetchLeaderboard(
        period: period,
        currentUserId: currentUserId,
        limit: limit,
      );
    }
    try {
      return await live.fetchLeaderboard(
        period: period,
        currentUserId: currentUserId,
        limit: limit,
      );
    } catch (_) {
      holder.usingFallback = true;
      return holder.localFallback.fetchLeaderboard(
        period: period,
        currentUserId: currentUserId,
        limit: limit,
      );
    }
  }
}

class SwitchableNotificationRepository implements NotificationRepository {
  SwitchableNotificationRepository({required this.live, required this.holder});

  final NotificationRepository live;
  final GamificationDataModeHolder holder;

  Future<T> _run<T>(
    Future<T> Function(NotificationRepository repo) call,
  ) async {
    if (holder.isSandbox) return call(holder.sandbox);
    if (holder.usingFallback) return call(holder.localFallback);
    try {
      return await call(live);
    } catch (_) {
      holder.usingFallback = true;
      return call(holder.localFallback);
    }
  }

  @override
  Future<List<AppNotification>> fetchNotifications(
    String userId, {
    int limit = 50,
  }) => _run((r) => r.fetchNotifications(userId, limit: limit));

  @override
  Future<AppNotification> createNotification(
    String userId, {
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic> payload = const {},
  }) => _run(
    (r) => r.createNotification(
      userId,
      type: type,
      title: title,
      body: body,
      payload: payload,
    ),
  );

  @override
  Future<void> markAsRead(String userId, String notificationId) =>
      _run((r) => r.markAsRead(userId, notificationId));

  @override
  Future<void> markAllAsRead(String userId) =>
      _run((r) => r.markAllAsRead(userId));

  @override
  Future<void> deleteNotification(String userId, String notificationId) =>
      _run((r) => r.deleteNotification(userId, notificationId));
}
