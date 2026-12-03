/// Action category tracked by a daily challenge.
enum DailyChallengeType {
  discoverLandmarks('discover_landmarks', 'Explore Landmarks'),
  completeQuests('complete_quests', 'Complete Quests'),
  submitPhotos('submit_photos', 'Photo Challenges'),
  unlockStories('unlock_stories', 'Historical Stories'),
  dailyCheckIn('daily_checkin', 'Daily Check-In');

  const DailyChallengeType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static DailyChallengeType fromDb(Object? raw) {
    if (raw is! String) return DailyChallengeType.discoverLandmarks;
    for (final t in values) {
      if (t.dbValue == raw) return t;
    }
    return DailyChallengeType.discoverLandmarks;
  }
}

/// Row from `public.daily_challenges`.
class DailyChallenge {
  const DailyChallenge({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.type,
    required this.targetValue,
    required this.xpReward,
    required this.activeDate,
  });

  final String id;
  final String code;
  final String title;
  final String description;
  final DailyChallengeType type;
  final int targetValue;
  final int xpReward;
  final DateTime activeDate;

  factory DailyChallenge.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final code = map['code'];
    if (id is! String || id.isEmpty || code is! String || code.isEmpty) {
      throw const FormatException('daily_challenge row is missing id or code');
    }
    return DailyChallenge(
      id: id,
      code: code,
      title: (map['title'] as String?)?.trim() ?? code,
      description: (map['description'] as String?)?.trim() ?? '',
      type: DailyChallengeType.fromDb(map['challenge_type']),
      targetValue: ((map['target_value'] as num?)?.toInt() ?? 1).clamp(1, 10000),
      xpReward: (map['xp_reward'] as num?)?.toInt() ?? 0,
      activeDate: DateTime.tryParse(map['active_date']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

/// Combined daily challenge definition + the signed-in user's progress.
class UserDailyChallenge {
  const UserDailyChallenge({
    required this.challenge,
    this.progress = 0,
    this.completedAt,
    this.claimedAt,
  });

  final DailyChallenge challenge;
  final int progress;
  final DateTime? completedAt;
  final DateTime? claimedAt;

  bool get isCompleted =>
      completedAt != null || progress >= challenge.targetValue;

  bool get isClaimed => claimedAt != null;

  /// True when the challenge is completed and its XP reward has not been claimed yet.
  bool get canClaim => isCompleted && !isClaimed;

  int get clampedProgress => progress.clamp(0, challenge.targetValue);

  double get progressFraction =>
      (progress / challenge.targetValue).clamp(0.0, 1.0);

  UserDailyChallenge copyWith({
    int? progress,
    DateTime? completedAt,
    DateTime? claimedAt,
  }) =>
      UserDailyChallenge(
        challenge: challenge,
        progress: progress ?? this.progress,
        completedAt: completedAt ?? this.completedAt,
        claimedAt: claimedAt ?? this.claimedAt,
      );
}

