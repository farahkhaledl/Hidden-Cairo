/// Categories of in-app notifications in Hidden Cairo.
enum NotificationType {
  levelUp('level_up', 'Level Up'),
  achievementUnlocked('achievement_unlocked', 'Achievement'),
  badgeEarned('badge_earned', 'New Badge'),
  streakMilestone('streak_milestone', 'Streak'),
  monthlyChallenge('monthly_challenge', 'Monthly Challenge'),
  system('system', 'Hidden Cairo');

  const NotificationType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static NotificationType fromDb(Object? raw) {
    if (raw is! String) return NotificationType.system;
    if (raw == 'daily_challenge') return NotificationType.monthlyChallenge;
    for (final t in values) {
      if (t.dbValue == raw) return t;
    }
    return NotificationType.system;
  }
}

/// Single row from `public.notifications`.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.payload = const {},
    this.isRead = false,
  });

  final String id;
  final String userId;
  final NotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic> payload;
  final bool isRead;
  final DateTime createdAt;

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final userId = map['user_id'];
    if (id is! String || id.isEmpty || userId is! String || userId.isEmpty) {
      throw const FormatException('notification row is missing id or user_id');
    }
    final rawPayload = map['payload'];
    return AppNotification(
      id: id,
      userId: userId,
      type: NotificationType.fromDb(map['type']),
      title: (map['title'] as String?)?.trim() ?? 'Notification',
      body: (map['body'] as String?)?.trim() ?? '',
      payload: rawPayload is Map
          ? Map<String, dynamic>.from(rawPayload)
          : const {},
      isRead: map['is_read'] == true,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        userId: userId,
        type: type,
        title: title,
        body: body,
        payload: payload,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );
}

