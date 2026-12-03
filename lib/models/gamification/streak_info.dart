/// Single calendar day entry in the 7-day streak strip.
class StreakDayStatus {
  const StreakDayStatus({
    required this.date,
    required this.isActive,
    required this.isToday,
  });

  final DateTime date;
  final bool isActive;
  final bool isToday;
}

/// Aggregated streak presentation model derived from [XpSummary] + check-in history.
class StreakInfo {
  const StreakInfo({
    required this.currentStreak,
    required this.longestStreak,
    required this.checkedInToday,
    required this.atRisk,
    required this.recentDays,
    this.lastActiveDate,
    this.nextMilestone,
  });

  final int currentStreak;
  final int longestStreak;
  final DateTime? lastActiveDate;
  final bool checkedInToday;
  final bool atRisk;
  final List<StreakDayStatus> recentDays;
  final int? nextMilestone;

  StreakInfo copyWith({
    int? currentStreak,
    int? longestStreak,
    DateTime? lastActiveDate,
    bool? checkedInToday,
    bool? atRisk,
    List<StreakDayStatus>? recentDays,
    int? nextMilestone,
  }) =>
      StreakInfo(
        currentStreak: currentStreak ?? this.currentStreak,
        longestStreak: longestStreak ?? this.longestStreak,
        lastActiveDate: lastActiveDate ?? this.lastActiveDate,
        checkedInToday: checkedInToday ?? this.checkedInToday,
        atRisk: atRisk ?? this.atRisk,
        recentDays: recentDays ?? this.recentDays,
        nextMilestone: nextMilestone ?? this.nextMilestone,
      );
}

