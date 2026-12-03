import 'dart:math' as math;

import '../models/gamification/streak_info.dart';

/// Result of evaluating a daily check-in against a user's current streak state.
class StreakEvaluation {
  const StreakEvaluation({
    required this.newStreak,
    required this.newLongestStreak,
    required this.alreadyCheckedInToday,
    required this.wasReset,
    required this.milestoneReached,
  });

  final int newStreak;
  final int newLongestStreak;
  final bool alreadyCheckedInToday;
  final bool wasReset;

  /// Non-null when this check-in hits one of [StreakCalculator.milestones].
  final int? milestoneReached;
}

/// Pure daily streak evaluation and 7-day calendar helper (Member 5).
abstract final class StreakCalculator {
  /// Streak lengths that award milestone notifications and bonus XP.
  static const List<int> milestones = [3, 7, 14, 30, 60, 100];

  /// Normalises a timestamp to a local calendar date (midnight).
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Evaluates what happens when the user checks in on [now].
  static StreakEvaluation evaluateCheckIn({
    required int currentStreak,
    required int longestStreak,
    required DateTime? lastActiveDate,
    required DateTime now,
  }) {
    final today = dateOnly(now);
    final last = lastActiveDate == null ? null : dateOnly(lastActiveDate);

    if (last != null && last == today) {
      return StreakEvaluation(
        newStreak: math.max(1, currentStreak),
        newLongestStreak: math.max(longestStreak, math.max(1, currentStreak)),
        alreadyCheckedInToday: true,
        wasReset: false,
        milestoneReached: null,
      );
    }

    final yesterday = today.subtract(const Duration(days: 1));
    final continued = last != null && last == yesterday;
    final wasReset = !continued && last != null && currentStreak > 0;
    final newStreak = continued ? currentStreak + 1 : 1;
    final newLongest = math.max(longestStreak, newStreak);
    final milestone = milestones.contains(newStreak) ? newStreak : null;

    return StreakEvaluation(
      newStreak: newStreak,
      newLongestStreak: newLongest,
      alreadyCheckedInToday: false,
      wasReset: wasReset,
      milestoneReached: milestone,
    );
  }

  /// True when the user has an active streak from yesterday and hasn't checked
  /// in yet today.
  static bool isStreakAtRisk({
    required int currentStreak,
    required DateTime? lastActiveDate,
    required DateTime now,
  }) {
    if (currentStreak <= 0 || lastActiveDate == null) return false;
    final today = dateOnly(now);
    final last = dateOnly(lastActiveDate);
    return today.difference(last).inDays == 1;
  }

  /// True when more than one full calendar day has elapsed since [lastActiveDate].
  static bool isStreakBroken({
    required int currentStreak,
    required DateTime? lastActiveDate,
    required DateTime now,
  }) {
    if (currentStreak <= 0 || lastActiveDate == null) return false;
    final today = dateOnly(now);
    final last = dateOnly(lastActiveDate);
    return today.difference(last).inDays >= 2;
  }

  /// Next upcoming milestone strictly greater than [currentStreak], or `null`
  /// if all milestones have been achieved.
  static int? nextMilestone(int currentStreak) {
    for (final m in milestones) {
      if (m > currentStreak) return m;
    }
    return null;
  }

  /// Returns a chronological 7-day window ending on [now].
  static List<StreakDayStatus> lastSevenDays({
    required DateTime now,
    required Set<DateTime> activeDates,
  }) {
    final today = dateOnly(now);
    final normalisedActive = {for (final d in activeDates) dateOnly(d)};
    return List<StreakDayStatus>.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      return StreakDayStatus(
        date: day,
        isActive: normalisedActive.contains(day),
        isToday: day == today,
      );
    });
  }
}

