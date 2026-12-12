import 'package:flutter/material.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../models/gamification/streak_info.dart';

/// Displays current/longest streak metrics plus a 7-day explorer activity strip.
class StreakFlameCard extends StatelessWidget {
  const StreakFlameCard({super.key, required this.streak});

  final StreakInfo streak;

  static const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return HcCard(
      translucent: true,
      blur: false,
      padding: const EdgeInsets.all(HcSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: HcColors.gold.withValues(alpha: 0.16),
                  border: Border.all(color: HcColors.gold, width: 1.5),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: HcColors.goldLight,
                  size: 32,
                ),
              ),
              const SizedBox(width: HcSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${streak.currentStreak} Day${streak.currentStreak == 1 ? '' : 's'}',
                      style: HcText.title,
                    ),
                    Text(
                      streak.checkedInToday
                          ? 'Active today · Best: ${streak.longestStreak} days'
                          : streak.atRisk
                          ? 'Check in today to keep your streak alive!'
                          : 'Best streak: ${streak.longestStreak} days',
                      style: HcText.caption.copyWith(
                        color: streak.atRisk ? HcColors.warning : HcColors.sand,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: HcSpace.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final day in streak.recentDays)
                Column(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            day.isActive ? HcColors.gold : HcColors.plumRaised,
                        border: Border.all(
                          color:
                              day.isToday
                                  ? HcColors.goldLight
                                  : HcColors.goldHairline,
                          width: day.isToday ? 1.8 : 1,
                        ),
                      ),
                      child: Icon(
                        day.isActive
                            ? Icons.check_rounded
                            : Icons.circle_outlined,
                        size: 16,
                        color:
                            day.isActive
                                ? HcColors.plumDeep
                                : HcColors.sandMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _dayLetters[day.date.weekday - 1],
                      style: HcText.caption.copyWith(
                        color: day.isToday ? HcColors.goldLight : HcColors.sand,
                        fontWeight:
                            day.isToday ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
