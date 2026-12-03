import 'dart:math' as math;

import '../core/errors/app_exception.dart';
import '../models/gamification/achievement.dart';
import '../models/gamification/app_notification.dart';
import '../models/gamification/badge.dart';
import '../models/gamification/daily_challenge.dart';
import '../models/gamification/leaderboard_entry.dart';
import '../models/gamification/xp_progress.dart';
import '../services/streak_calculator.dart';
import '../services/xp_calculator.dart';
import 'gamification_repository.dart';
import 'leaderboard_repository.dart';
import 'notification_repository.dart';

/// Data-source mode used by the switchable repository wrappers.
///
/// Production always runs in [live] (Supabase). [sandbox] is used by unit/widget
/// tests and the optional Local Sandbox toggle on `TestingHomeScreen`.
enum GamificationDataMode { live, sandbox }

/// Self-contained in-memory store mirroring the Postgres Member 5 RPCs.
///
/// Used for:
/// 1. Deterministic unit & widget tests (fast, zero network).
/// 2. The optional **Local Sandbox Mode** on `TestingHomeScreen` so Member 5
///    can manually test all 8 screens and every event on-device immediately.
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
  late List<DailyChallenge> _challengeCatalog;

  final Map<String, XpSummary> _summaries = {};
  final Map<String, List<XpTransaction>> _transactions = {};
  final Map<String, Set<String>> _seenRefs = {};
  final Map<String, Map<String, ({int progress, DateTime? unlockedAt})>>
      _userAchievements = {};
  final Map<String, Map<String, DateTime>> _userBadges = {};
  final Map<
      String,
      Map<String, ({int progress, DateTime? completedAt, DateTime? claimedAt})>>
      _userChallenges = {};
  final Map<String, List<AppNotification>> _notifications = {};

  /// Sample peer explorers for leaderboard preview in sandbox mode.
  final List<({String id, String name, int totalXp, int weeklyXp, String? badge})>
      _peerExplorers = const [
    (id: 'peer-1', name: '@cairo_chronicler', totalXp: 1480, weeklyXp: 420, badge: 'cairo_keeper'),
    (id: 'peer-2', name: '@nile_scout', totalXp: 960, weeklyXp: 310, badge: 'sphinx_eye'),
    (id: 'peer-3', name: '@al_muizz_walker', totalXp: 640, weeklyXp: 245, badge: 'citadel_solver'),
    (id: 'peer-4', name: '@zamalek_nomad', totalXp: 320, weeklyXp: 110, badge: 'muizz_walker'),
    (id: 'peer-5', name: '@bab_zuweila', totalXp: 150, weeklyXp: 65, badge: null),
  ];

  /// Resets all sandbox state back to a clean initial seed.
  void reset() {
    _idSeq = 0;
    _summaries.clear();
    _transactions.clear();
    _seenRefs.clear();
    _userAchievements.clear();
    _userBadges.clear();
    _userChallenges.clear();
    _notifications.clear();

    final today = StreakCalculator.dateOnly(_clock());

    _achievementCatalog = const [
      Achievement(
        id: 'ach-1',
        code: 'first_footsteps',
        title: 'First Footsteps',
        description: 'Discover 3 hidden historical landmarks in Cairo.',
        category: AchievementCategory.exploration,
        iconKey: 'compass',
        targetValue: 3,
        xpReward: 100,
        sortOrder: 1,
      ),
      Achievement(
        id: 'ach-2',
        code: 'quest_seeker',
        title: 'Quest Seeker',
        description: 'Complete 2 cultural quests across Old Cairo.',
        category: AchievementCategory.quests,
        iconKey: 'key',
        targetValue: 2,
        xpReward: 150,
        sortOrder: 2,
      ),
      Achievement(
        id: 'ach-3',
        code: 'lens_of_cairo',
        title: 'Lens of Cairo',
        description: 'Submit 3 verified photo challenges.',
        category: AchievementCategory.photos,
        iconKey: 'camera',
        targetValue: 3,
        xpReward: 120,
        sortOrder: 3,
      ),
      Achievement(
        id: 'ach-4',
        code: 'story_keeper',
        title: 'Story Keeper',
        description: 'Unlock 4 historical stories in your journal.',
        category: AchievementCategory.exploration,
        iconKey: 'scroll',
        targetValue: 4,
        xpReward: 120,
        sortOrder: 4,
      ),
      Achievement(
        id: 'ach-5',
        code: 'week_wanderer',
        title: 'Seven Nights',
        description: 'Keep an active exploration streak for 7 days.',
        category: AchievementCategory.streaks,
        iconKey: 'flame',
        targetValue: 7,
        xpReward: 200,
        sortOrder: 5,
      ),
      Achievement(
        id: 'ach-6',
        code: 'social_trailhead',
        title: 'Cairo Vanguard',
        description: 'Reach Level 5 and climb the explorer ranks.',
        category: AchievementCategory.social,
        iconKey: 'crown',
        targetValue: 5,
        xpReward: 250,
        sortOrder: 6,
      ),
    ];

    _badgeCatalog = const [
      GamificationBadge(
        id: 'badge-1',
        code: 'muizz_walker',
        title: 'Al-Muizz Walker',
        description: 'Awarded for uncovering your first Cairo landmarks.',
        tier: BadgeTier.bronze,
        iconKey: 'compass',
        achievementId: 'ach-1',
        sortOrder: 1,
      ),
      GamificationBadge(
        id: 'badge-2',
        code: 'citadel_solver',
        title: 'Citadel Solver',
        description: 'Master of Old Cairo riddles and quests.',
        tier: BadgeTier.silver,
        iconKey: 'key',
        achievementId: 'ach-2',
        sortOrder: 2,
      ),
      GamificationBadge(
        id: 'badge-3',
        code: 'sphinx_eye',
        title: 'Eye of the Sphinx',
        description: 'Captured Cairo’s hidden architectural wonders.',
        tier: BadgeTier.gold,
        iconKey: 'camera',
        achievementId: 'ach-3',
        sortOrder: 3,
      ),
      GamificationBadge(
        id: 'badge-4',
        code: 'nile_scribe',
        title: 'Nile Scribe',
        description: 'Preserved forgotten stories of Islamic Cairo.',
        tier: BadgeTier.silver,
        iconKey: 'scroll',
        achievementId: 'ach-4',
        sortOrder: 4,
      ),
      GamificationBadge(
        id: 'badge-5',
        code: 'eternal_flame',
        title: 'Eternal Flame',
        description: 'Maintained a 7-day exploration streak.',
        tier: BadgeTier.gold,
        iconKey: 'flame',
        achievementId: 'ach-5',
        sortOrder: 5,
      ),
      GamificationBadge(
        id: 'badge-6',
        code: 'cairo_keeper',
        title: 'Keeper of Cairo',
        description: 'An elite explorer celebrated on the leaderboard.',
        tier: BadgeTier.royal,
        iconKey: 'crown',
        achievementId: 'ach-6',
        sortOrder: 6,
      ),
    ];

    _challengeCatalog = [
      DailyChallenge(
        id: 'dc-1',
        code: 'daily_discover_2',
        title: 'Alleyway Discovery',
        description: 'Discover 2 historical landmarks today.',
        type: DailyChallengeType.discoverLandmarks,
        targetValue: 2,
        xpReward: 60,
        activeDate: today,
      ),
      DailyChallenge(
        id: 'dc-2',
        code: 'daily_quest_1',
        title: 'Riddle of the Day',
        description: 'Complete 1 cultural quest today.',
        type: DailyChallengeType.completeQuests,
        targetValue: 1,
        xpReward: 100,
        activeDate: today,
      ),
      DailyChallenge(
        id: 'dc-3',
        code: 'daily_photo_1',
        title: 'Golden Hour Shot',
        description: 'Submit 1 photo challenge today.',
        type: DailyChallengeType.submitPhotos,
        targetValue: 1,
        xpReward: 50,
        activeDate: today,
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

    // Seed realistic starter progress for interactive manual testing on-device.
    final yesterday = StreakCalculator.dateOnly(now).subtract(const Duration(days: 1));
    final seeded = XpSummary(
      userId: userId,
      totalXp: 240,
      weeklyXp: 140,
      level: XpCalculator.levelForXp(240),
      currentStreak: 2,
      longestStreak: 5,
      lastActiveDate: yesterday,
      pinnedBadgeId: 'badge-1',
      updatedAt: now,
    );
    _summaries[userId] = seeded;
    _transactions[userId] = [
      XpTransaction(
        id: _nextId('tx'),
        userId: userId,
        amount: 150,
        source: XpSource.questCompletion,
        description: 'Completed Khan El-Khalili Mystery',
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
      XpTransaction(
        id: _nextId('tx'),
        userId: userId,
        amount: 50,
        source: XpSource.landmarkDiscovery,
        description: 'Discovered Bab Zuweila',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      XpTransaction(
        id: _nextId('tx'),
        userId: userId,
        amount: 40,
        source: XpSource.storyUnlock,
        description: 'Unlocked Story of Sultan Qalawun',
        createdAt: now.subtract(const Duration(days: 2)),
      ),
    ];
    _userAchievements[userId] = {
      'ach-1': (progress: 3, unlockedAt: now.subtract(const Duration(days: 1))),
      'ach-2': (progress: 1, unlockedAt: null),
      'ach-3': (progress: 1, unlockedAt: null),
      'ach-5': (progress: 2, unlockedAt: null),
    };
    _userBadges[userId] = {
      'badge-1': now.subtract(const Duration(days: 1)),
    };
    _userChallenges[userId] = {
      'dc-1': (progress: 1, completedAt: null, claimedAt: null),
    };
    _notifications[userId] = [
      AppNotification(
        id: _nextId('notif'),
        userId: userId,
        type: NotificationType.badgeEarned,
        title: 'Badge Earned: Al-Muizz Walker',
        body: 'Awarded for uncovering your first Cairo landmarks.',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      AppNotification(
        id: _nextId('notif'),
        userId: userId,
        type: NotificationType.levelUp,
        title: 'Level 2 Reached!',
        body: 'Keep exploring Old Cairo to reach Level 3.',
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
    int limit = 30,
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
  Future<List<UserDailyChallenge>> fetchDailyChallenges(String userId) async {
    _ensureUser(userId);
    final prog = _userChallenges[userId] ?? const {};
    return [
      for (final c in _challengeCatalog)
        UserDailyChallenge(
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

    _transactions.putIfAbsent(userId, () => []).insert(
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
    final newlyUnlocked = prev.unlockedAt == null && nextProg >= ach.targetValue;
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
      for (final badge in _badgeCatalog.where((b) => b.achievementId == ach.id)) {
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
  Future<void> advanceDailyChallenge(
    String userId, {
    required DailyChallengeType type,
    int delta = 1,
  }) async {
    _ensureUser(userId);
    if (delta <= 0) return;
    final map = _userChallenges.putIfAbsent(userId, () => {});
    for (final c in _challengeCatalog.where((dc) => dc.type == type)) {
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
          type: NotificationType.dailyChallenge,
          title: 'Daily Challenge Complete!',
          body: 'Claim your +${c.xpReward} XP reward for ${c.title}.',
          payload: {'challenge_id': c.id},
        );
      }
    }
  }

  @override
  Future<XpSummary> claimDailyChallenge(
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
      throw GamificationFailure(GamificationFailureKind.challengeAlreadyClaimed);
    }
    map[challengeId] = (
      progress: cur.progress,
      completedAt: cur.completedAt ?? _clock(),
      claimedAt: _clock(),
    );
    return awardXp(
      userId: userId,
      amount: ch.xpReward,
      source: XpSource.dailyChallenge,
      referenceId: 'daily_challenge:${ch.id}',
      description: 'Completed daily challenge: ${ch.title}',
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
    final myBadgeCode = _badgeCatalog
        .where((b) => b.id == me.pinnedBadgeId)
        .firstOrNull
        ?.code;

    final raw = <({
      String userId,
      String displayName,
      int xp,
      int level,
      String? badgeCode,
      bool isMe,
    })>[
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

/// Thin coordinator holding the current [GamificationDataMode] (Live Supabase
/// vs. Local Sandbox) for `TestingHomeScreen`.
class GamificationDataModeHolder {
  GamificationDataModeHolder({
    GamificationDataMode initial = GamificationDataMode.live,
    SandboxGamificationStore? sandbox,
  })  : mode = initial,
        sandbox = sandbox ?? SandboxGamificationStore(seedDemoUser: true);

  GamificationDataMode mode;
  final SandboxGamificationStore sandbox;

  bool get isSandbox => mode == GamificationDataMode.sandbox;
}

class SwitchableGamificationRepository implements GamificationRepository {
  SwitchableGamificationRepository({
    required this.live,
    required this.holder,
  });

  final GamificationRepository live;
  final GamificationDataModeHolder holder;

  GamificationRepository get _active => holder.isSandbox ? holder.sandbox : live;

  @override
  Future<XpSummary> fetchSummary(String userId) => _active.fetchSummary(userId);

  @override
  Future<List<XpTransaction>> fetchTransactions(String userId, {int limit = 30}) =>
      _active.fetchTransactions(userId, limit: limit);

  @override
  Future<List<UserAchievement>> fetchAchievements(String userId) =>
      _active.fetchAchievements(userId);

  @override
  Future<List<UserBadge>> fetchBadges(String userId) =>
      _active.fetchBadges(userId);

  @override
  Future<List<UserDailyChallenge>> fetchDailyChallenges(String userId) =>
      _active.fetchDailyChallenges(userId);

  @override
  Future<XpSummary> awardXp({
    required String userId,
    required int amount,
    required XpSource source,
    String? referenceId,
    String? description,
  }) =>
      _active.awardXp(
        userId: userId,
        amount: amount,
        source: source,
        referenceId: referenceId,
        description: description,
      );

  @override
  Future<XpSummary> recordDailyCheckIn(String userId) =>
      _active.recordDailyCheckIn(userId);

  @override
  Future<bool> incrementAchievement(
    String userId, {
    required String code,
    int delta = 1,
  }) =>
      _active.incrementAchievement(userId, code: code, delta: delta);

  @override
  Future<void> advanceDailyChallenge(
    String userId, {
    required DailyChallengeType type,
    int delta = 1,
  }) =>
      _active.advanceDailyChallenge(userId, type: type, delta: delta);

  @override
  Future<XpSummary> claimDailyChallenge(String userId, String challengeId) =>
      _active.claimDailyChallenge(userId, challengeId);

  @override
  Future<void> pinBadge(String userId, String? badgeId) =>
      _active.pinBadge(userId, badgeId);
}

class SwitchableLeaderboardRepository implements LeaderboardRepository {
  SwitchableLeaderboardRepository({
    required this.live,
    required this.holder,
  });

  final LeaderboardRepository live;
  final GamificationDataModeHolder holder;

  LeaderboardRepository get _active => holder.isSandbox ? holder.sandbox : live;

  @override
  Future<List<LeaderboardEntry>> fetchLeaderboard({
    required LeaderboardPeriod period,
    required String currentUserId,
    int limit = 50,
  }) =>
      _active.fetchLeaderboard(
        period: period,
        currentUserId: currentUserId,
        limit: limit,
      );
}

class SwitchableNotificationRepository implements NotificationRepository {
  SwitchableNotificationRepository({
    required this.live,
    required this.holder,
  });

  final NotificationRepository live;
  final GamificationDataModeHolder holder;

  NotificationRepository get _active => holder.isSandbox ? holder.sandbox : live;

  @override
  Future<List<AppNotification>> fetchNotifications(
    String userId, {
    int limit = 50,
  }) =>
      _active.fetchNotifications(userId, limit: limit);

  @override
  Future<AppNotification> createNotification(
    String userId, {
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic> payload = const {},
  }) =>
      _active.createNotification(
        userId,
        type: type,
        title: title,
        body: body,
        payload: payload,
      );

  @override
  Future<void> markAsRead(String userId, String notificationId) =>
      _active.markAsRead(userId, notificationId);

  @override
  Future<void> markAllAsRead(String userId) => _active.markAllAsRead(userId);

  @override
  Future<void> deleteNotification(String userId, String notificationId) =>
      _active.deleteNotification(userId, notificationId);
}

