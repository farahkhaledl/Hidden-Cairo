import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/gamification_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../services/streak_calculator.dart';
import 'widgets/gamification_icons.dart';
import 'widgets/streak_flame_card.dart';

/// Page 7 (Member 5): Streaks — daily explorer check-in, 7-day calendar strip,
/// longest streak record, and streak milestone bonuses.
class StreaksScreen extends StatelessWidget {
  const StreaksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final g = context.gamification;
    final streak = g.streakInfo;

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: GamificationVisuals.maybeBackButton(context),
        title: const Text('Streaks'),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CairoBackdrop(skylineHeight: .24)),
          SafeArea(
            child: RefreshIndicator(
              color: HcColors.gold,
              backgroundColor: HcColors.plum,
              onRefresh: g.load,
              child: ListView(
                padding: const EdgeInsets.all(HcSpace.lg),
                children: [
                  HcEntrance(index: 0, child: StreakFlameCard(streak: streak)),
                  const SizedBox(height: HcSpace.md),

                  HcEntrance(
                    index: 1,
                    child: HcButton(
                      label:
                          streak.checkedInToday
                              ? 'Checked In Today'
                              : 'Check In Today',
                      icon:
                          streak.checkedInToday
                              ? Icons.check_circle_outline
                              : Icons.local_fire_department_rounded,
                      loading: g.isMutating,
                      variant:
                          streak.checkedInToday
                              ? HcButtonVariant.outline
                              : HcButtonVariant.gold,
                      onPressed:
                          streak.checkedInToday || g.isMutating
                              ? null
                              : () async {
                                HapticFeedback.mediumImpact();
                                try {
                                  await g.recordDailyCheckIn();
                                  if (context.mounted) {
                                    HcFeedback.success(
                                      context,
                                      'Daily check-in recorded! +15 XP',
                                    );
                                  }
                                } on AppException catch (e) {
                                  if (context.mounted) {
                                    HcFeedback.error(context, e.message);
                                  }
                                }
                              },
                    ),
                  ),

                  const HcSectionLabel('Streak Milestones'),
                  HcEntrance(
                    index: 2,
                    child: HcCard(
                      translucent: true,
                      blur: false,
                      padding: const EdgeInsets.all(HcSpace.md),
                      child: Column(
                        children: [
                          for (
                            var i = 0;
                            i < StreakCalculator.milestones.length;
                            i++
                          ) ...[
                            if (i > 0) const Divider(height: HcSpace.md),
                            _MilestoneRow(
                              days: StreakCalculator.milestones[i],
                              reached:
                                  streak.longestStreak >=
                                  StreakCalculator.milestones[i],
                              isNext:
                                  streak.nextMilestone ==
                                  StreakCalculator.milestones[i],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    required this.days,
    required this.reached,
    required this.isNext,
  });

  final int days;
  final bool reached;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          reached
              ? Icons.local_fire_department_rounded
              : Icons.local_fire_department_outlined,
          color:
              reached
                  ? HcColors.gold
                  : isNext
                  ? HcColors.goldLight
                  : HcColors.sandMuted,
        ),
        const SizedBox(width: HcSpace.sm + 2),
        Expanded(
          child: Text(
            '$days-Day Explorer Streak',
            style: HcText.bodyStrong.copyWith(
              color: reached || isNext ? HcColors.ivory : HcColors.sandMuted,
            ),
          ),
        ),
        Text(
          reached ? 'Reached' : '+${days * 10} XP',
          style: HcText.caption.copyWith(
            color: reached ? HcColors.success : HcColors.goldLight,
          ),
        ),
      ],
    );
  }
}
