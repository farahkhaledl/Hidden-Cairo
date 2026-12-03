import '../../services/xp_calculator.dart';

/// Origin of an XP award in Hidden Cairo.
enum XpSource {
  landmarkDiscovery('landmark_discovery', 'Landmark Discovered'),
  questCompletion('quest_completion', 'Riddle / Quest Completed'),
  photoChallenge('photo_challenge', 'Photo Challenge'),
  storyUnlock('story_unlock', 'Story Unlocked'),
  favoriteSaved('favorite_saved', 'Landmark Saved'),
  monthlyChallenge('monthly_challenge', 'Monthly Challenge'),
  dailyCheckIn('daily_checkin', 'Daily Check-In'),
  achievementBonus('achievement_bonus', 'Achievement Unlocked'),
  streakBonus('streak_bonus', 'Streak Milestone'),
  other('other', 'Explorer Activity');

  const XpSource(this.dbValue, this.label);

  /// Snake-case identifier stored in Postgres `xp_transactions.source`.
  final String dbValue;

  /// Human-readable label shown in the XP history feed.
  final String label;

  static XpSource fromDb(Object? raw) {
    if (raw is! String) return XpSource.other;
    for (final s in values) {
      if (s.dbValue == raw) return s;
    }
    return XpSource.other;
  }
}

/// Derived level progress snapshot computed by [XpCalculator].
class LevelInfo {
  const LevelInfo({
    required this.level,
    required this.title,
    required this.totalXp,
    required this.currentLevelMinXp,
    required this.nextLevelMinXp,
    required this.xpIntoLevel,
    required this.xpNeededForNextLevel,
    required this.progress,
  });

  final int level;
  final String title;
  final int totalXp;
  final int currentLevelMinXp;
  final int nextLevelMinXp;
  final int xpIntoLevel;
  final int xpNeededForNextLevel;

  /// Fractional progress within the current level (`0.0` to `1.0`).
  final double progress;

  int get xpRemaining => (nextLevelMinXp - totalXp).clamp(0, nextLevelMinXp);
}

/// Single row from `public.xp_transactions`.
class XpTransaction {
  const XpTransaction({
    required this.id,
    required this.userId,
    required this.amount,
    required this.source,
    required this.createdAt,
    this.referenceId,
    this.description,
  });

  final String id;
  final String userId;
  final int amount;
  final XpSource source;
  final String? referenceId;
  final String? description;
  final DateTime createdAt;

  String get displayDescription =>
      (description != null && description!.trim().isNotEmpty)
          ? description!.trim()
          : source.label;

  factory XpTransaction.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final userId = map['user_id'];
    if (id is! String || id.isEmpty || userId is! String || userId.isEmpty) {
      throw const FormatException('xp_transaction row is missing id or user_id');
    }
    return XpTransaction(
      id: id,
      userId: userId,
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      source: XpSource.fromDb(map['source']),
      referenceId: map['reference_id'] as String?,
      description: map['description'] as String?,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

/// Row from `public.user_gamification`: aggregate XP, level, streak & pinned badge.
class XpSummary {
  const XpSummary({
    required this.userId,
    required this.totalXp,
    required this.weeklyXp,
    required this.level,
    required this.currentStreak,
    required this.longestStreak,
    this.lastActiveDate,
    this.pinnedBadgeId,
    this.updatedAt,
  });

  final String userId;
  final int totalXp;
  final int weeklyXp;
  final int level;
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastActiveDate;
  final String? pinnedBadgeId;
  final DateTime? updatedAt;

  /// Derived detailed level breakdown for UI progress bars.
  LevelInfo get levelInfo => XpCalculator.progressForXp(totalXp);

  factory XpSummary.empty(String userId) => XpSummary(
        userId: userId,
        totalXp: 0,
        weeklyXp: 0,
        level: 1,
        currentStreak: 0,
        longestStreak: 0,
      );

  factory XpSummary.fromMap(Map<String, dynamic> map) {
    final userId = map['user_id'];
    if (userId is! String || userId.isEmpty) {
      throw const FormatException('user_gamification row is missing user_id');
    }
    final totalXp = (map['total_xp'] as num?)?.toInt() ?? 0;
    final parsedLevel = (map['level'] as num?)?.toInt();
    return XpSummary(
      userId: userId,
      totalXp: totalXp,
      weeklyXp: (map['weekly_xp'] as num?)?.toInt() ?? 0,
      level: parsedLevel ?? XpCalculator.levelForXp(totalXp),
      currentStreak: (map['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (map['longest_streak'] as num?)?.toInt() ?? 0,
      lastActiveDate: _parseDate(map['last_active_date']),
      pinnedBadgeId: map['pinned_badge_id'] as String?,
      updatedAt: _parseDate(map['updated_at']),
    );
  }

  static DateTime? _parseDate(Object? v) =>
      v is String && v.isNotEmpty ? DateTime.tryParse(v)?.toLocal() : null;

  XpSummary copyWith({
    int? totalXp,
    int? weeklyXp,
    int? level,
    int? currentStreak,
    int? longestStreak,
    DateTime? lastActiveDate,
    String? pinnedBadgeId,
    bool clearPinnedBadge = false,
    DateTime? updatedAt,
  }) =>
      XpSummary(
        userId: userId,
        totalXp: totalXp ?? this.totalXp,
        weeklyXp: weeklyXp ?? this.weeklyXp,
        level: level ?? this.level,
        currentStreak: currentStreak ?? this.currentStreak,
        longestStreak: longestStreak ?? this.longestStreak,
        lastActiveDate: lastActiveDate ?? this.lastActiveDate,
        pinnedBadgeId: clearPinnedBadge ? null : (pinnedBadgeId ?? this.pinnedBadgeId),
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

