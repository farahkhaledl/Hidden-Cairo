/// Grouping categories for Cairo achievements.
enum AchievementCategory {
  exploration('exploration', 'Exploration'),
  quests('quests', 'Quests'),
  photos('photos', 'Photos'),
  social('social', 'Social'),
  streaks('streaks', 'Streaks');

  const AchievementCategory(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static AchievementCategory fromDb(Object? raw) {
    if (raw is! String) return AchievementCategory.exploration;
    for (final c in values) {
      if (c.dbValue == raw) return c;
    }
    return AchievementCategory.exploration;
  }
}

/// Static catalog entry from `public.achievements`.
class Achievement {
  const Achievement({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.category,
    required this.iconKey,
    required this.targetValue,
    required this.xpReward,
    this.sortOrder = 0,
  });

  final String id;
  final String code;
  final String title;
  final String description;
  final AchievementCategory category;
  final String iconKey;
  final int targetValue;
  final int xpReward;
  final int sortOrder;

  factory Achievement.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final code = map['code'];
    if (id is! String || id.isEmpty || code is! String || code.isEmpty) {
      throw const FormatException('achievement row is missing id or code');
    }
    return Achievement(
      id: id,
      code: code,
      title: (map['title'] as String?)?.trim() ?? code,
      description: (map['description'] as String?)?.trim() ?? '',
      category: AchievementCategory.fromDb(map['category']),
      iconKey: (map['icon_key'] as String?)?.trim() ?? 'star',
      targetValue: ((map['target_value'] as num?)?.toInt() ?? 1).clamp(
        1,
        1000000,
      ),
      xpReward: (map['xp_reward'] as num?)?.toInt() ?? 0,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Combined catalog achievement + the signed-in user's progress.
class UserAchievement {
  const UserAchievement({
    required this.achievement,
    this.progress = 0,
    this.unlockedAt,
  });

  final Achievement achievement;
  final int progress;
  final DateTime? unlockedAt;

  bool get isUnlocked =>
      unlockedAt != null || progress >= achievement.targetValue;

  double get progressFraction =>
      (progress / achievement.targetValue).clamp(0.0, 1.0);

  int get clampedProgress => progress.clamp(0, achievement.targetValue);

  UserAchievement copyWith({int? progress, DateTime? unlockedAt}) =>
      UserAchievement(
        achievement: achievement,
        progress: progress ?? this.progress,
        unlockedAt: unlockedAt ?? this.unlockedAt,
      );
}
