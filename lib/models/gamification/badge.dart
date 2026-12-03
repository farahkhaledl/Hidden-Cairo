/// Rarity/prestige tier for Hidden Cairo explorer badges.
enum BadgeTier {
  bronze('bronze', 'Bronze'),
  silver('silver', 'Silver'),
  gold('gold', 'Gold'),
  royal('royal', 'Royal');

  const BadgeTier(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static BadgeTier fromDb(Object? raw) {
    if (raw is! String) return BadgeTier.bronze;
    for (final t in values) {
      if (t.dbValue == raw) return t;
    }
    return BadgeTier.bronze;
  }
}

/// Static catalog entry from `public.badges`.
///
/// Named [GamificationBadge] to avoid colliding with Flutter Material's `Badge`.
class GamificationBadge {
  const GamificationBadge({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.tier,
    required this.iconKey,
    this.achievementId,
    this.sortOrder = 0,
  });

  final String id;
  final String code;
  final String title;
  final String description;
  final BadgeTier tier;
  final String iconKey;
  final String? achievementId;
  final int sortOrder;

  factory GamificationBadge.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final code = map['code'];
    if (id is! String || id.isEmpty || code is! String || code.isEmpty) {
      throw const FormatException('badge row is missing id or code');
    }
    return GamificationBadge(
      id: id,
      code: code,
      title: (map['title'] as String?)?.trim() ?? code,
      description: (map['description'] as String?)?.trim() ?? '',
      tier: BadgeTier.fromDb(map['tier']),
      iconKey: (map['icon_key'] as String?)?.trim() ?? 'medal',
      achievementId: map['achievement_id'] as String?,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Combined catalog badge + the signed-in user's ownership and pin status.
class UserBadge {
  const UserBadge({
    required this.badge,
    this.earnedAt,
    this.isPinned = false,
  });

  final GamificationBadge badge;
  final DateTime? earnedAt;
  final bool isPinned;

  bool get isEarned => earnedAt != null;

  UserBadge copyWith({
    DateTime? earnedAt,
    bool? isPinned,
  }) =>
      UserBadge(
        badge: badge,
        earnedAt: earnedAt ?? this.earnedAt,
        isPinned: isPinned ?? this.isPinned,
      );
}

