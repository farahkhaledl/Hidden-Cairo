/// Action category tracked by a monthly expedition challenge.
enum MonthlyChallengeType {
  discoverLandmarks('discover_landmarks', 'Explore Landmarks'),
  completeQuests('complete_quests', 'Solve Riddles & Quests'),
  submitPhotos('submit_photos', 'Photo Challenges'),
  unlockStories('unlock_stories', 'Historical Stories'),
  saveFavorites('save_favorites', 'Curate Favorites'),
  dailyCheckIn('daily_checkin', 'Explorer Check-Ins');

  const MonthlyChallengeType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static MonthlyChallengeType fromDb(Object? raw) {
    if (raw is! String) return MonthlyChallengeType.discoverLandmarks;
    for (final t in values) {
      if (t.dbValue == raw) return t;
    }
    return MonthlyChallengeType.discoverLandmarks;
  }
}

/// Row from `public.monthly_challenges`.
class MonthlyChallenge {
  const MonthlyChallenge({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.type,
    required this.targetValue,
    required this.xpReward,
    required this.activeMonth,
  });

  final String id;
  final String code;
  final String title;
  final String description;
  final MonthlyChallengeType type;
  final int targetValue;
  final int xpReward;

  /// First day of the month this challenge belongs to (e.g. `2026-12-01`).
  final DateTime activeMonth;

  static DateTime monthStart(DateTime d) => DateTime(d.year, d.month, 1);

  factory MonthlyChallenge.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final code = map['code'];
    if (id is! String || id.isEmpty || code is! String || code.isEmpty) {
      throw const FormatException(
        'monthly_challenge row is missing id or code',
      );
    }
    final rawDate = map['active_month'] ?? map['active_date'];
    final parsed =
        DateTime.tryParse(rawDate?.toString() ?? '')?.toLocal() ??
        DateTime.now();
    return MonthlyChallenge(
      id: id,
      code: code,
      title: (map['title'] as String?)?.trim() ?? code,
      description: (map['description'] as String?)?.trim() ?? '',
      type: MonthlyChallengeType.fromDb(map['challenge_type']),
      targetValue: ((map['target_value'] as num?)?.toInt() ?? 1).clamp(
        1,
        10000,
      ),
      xpReward: (map['xp_reward'] as num?)?.toInt() ?? 0,
      activeMonth: monthStart(parsed),
    );
  }
}

/// Combined monthly challenge definition + the signed-in user's progress.
class UserMonthlyChallenge {
  const UserMonthlyChallenge({
    required this.challenge,
    this.progress = 0,
    this.completedAt,
    this.claimedAt,
  });

  final MonthlyChallenge challenge;
  final int progress;
  final DateTime? completedAt;
  final DateTime? claimedAt;

  bool get isCompleted =>
      completedAt != null || progress >= challenge.targetValue;

  bool get isClaimed => claimedAt != null;

  /// True when completed and its XP reward has not been claimed yet.
  bool get canClaim => isCompleted && !isClaimed;

  int get clampedProgress => progress.clamp(0, challenge.targetValue);

  double get progressFraction =>
      (progress / challenge.targetValue).clamp(0.0, 1.0);

  UserMonthlyChallenge copyWith({
    int? progress,
    DateTime? completedAt,
    DateTime? claimedAt,
  }) => UserMonthlyChallenge(
    challenge: challenge,
    progress: progress ?? this.progress,
    completedAt: completedAt ?? this.completedAt,
    claimedAt: claimedAt ?? this.claimedAt,
  );
}
