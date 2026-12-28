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
import '../../models/gamification/monthly_challenge.dart';
import 'widgets/gamification_icons.dart';

/// Page 6 (Member 5): Monthly Challenges — month-long Historic Cairo
/// expeditions tied to the 7 featured landmarks, with live progress and 1-tap
/// XP claiming.
class MonthlyChallengesScreen extends StatelessWidget {
  const MonthlyChallengesScreen({super.key});

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  (String title, String countdown) _monthHeader() {
    final now = DateTime.now();
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    final daysLeft =
        nextMonth.difference(DateTime(now.year, now.month, now.day)).inDays;
    final name = _monthNames[now.month - 1];
    return (
      '$name Expedition',
      '$daysLeft day${daysLeft == 1 ? '' : 's'} remaining this month',
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gamification;
    final challenges = g.monthlyChallenges;
    final completedCount = challenges.where((c) => c.isCompleted).length;
    final (monthTitle, monthCountdown) = _monthHeader();

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: GamificationVisuals.maybeBackButton(context),
        title: const Text('Monthly Challenges'),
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
                  HcEntrance(
                    index: 0,
                    child: HcCard(
                      translucent: true,
                      blur: false,
                      padding: const EdgeInsets.all(HcSpace.md),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: HcColors.gold.withValues(alpha: 0.16),
                              border: Border.all(color: HcColors.goldBorder),
                            ),
                            child: const Icon(
                              Icons.calendar_month_rounded,
                              color: HcColors.goldLight,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: HcSpace.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(monthTitle, style: HcText.headline),
                                Text(
                                  '$completedCount/${challenges.length} completed · $monthCountdown',
                                  style: HcText.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: HcSpace.md),

                  if (challenges.isEmpty)
                    HcCard(
                      translucent: true,
                      blur: false,
                      padding: const EdgeInsets.all(HcSpace.lg),
                      child: Text(
                        'No monthly challenges active right now. Pull to refresh.',
                        textAlign: TextAlign.center,
                        style: HcText.body,
                      ),
                    )
                  else
                    for (var i = 0; i < challenges.length; i++) ...[
                      HcEntrance(
                        index: i + 1,
                        child: _MonthlyChallengeCard(
                          item: challenges[i],
                          busy: g.isMutating,
                          onClaim: () async {
                            HapticFeedback.mediumImpact();
                            final reward = challenges[i].challenge.xpReward;
                            try {
                              await g.claimMonthlyChallenge(
                                challenges[i].challenge.id,
                              );
                              if (context.mounted) {
                                HcFeedback.success(
                                  context,
                                  'Claimed +$reward XP!',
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
                      const SizedBox(height: HcSpace.md),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyChallengeCard extends StatelessWidget {
  const _MonthlyChallengeCard({
    required this.item,
    required this.busy,
    required this.onClaim,
  });

  final UserMonthlyChallenge item;
  final bool busy;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final c = item.challenge;
    return HcCard(
      translucent: true,
      blur: false,
      padding: const EdgeInsets.all(HcSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: HcColors.gold.withValues(alpha: 0.16),
                ),
                child: Icon(
                  GamificationVisuals.iconForChallenge(c.type),
                  color: HcColors.goldLight,
                ),
              ),
              const SizedBox(width: HcSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.title, style: HcText.bodyStrong),
                    Text(c.description, style: HcText.caption),
                  ],
                ),
              ),
              const SizedBox(width: HcSpace.sm),
              Text(
                '+${c.xpReward} XP',
                style: HcText.bodyStrong.copyWith(color: HcColors.goldLight),
              ),
            ],
          ),
          const SizedBox(height: HcSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: item.progressFraction),
              duration: HcMotion.of(context, const Duration(milliseconds: 420)),
              curve: HcMotion.emphasized,
              builder:
                  (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 7,
                    backgroundColor: HcColors.plumRaised,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      item.isCompleted ? HcColors.success : HcColors.gold,
                    ),
                  ),
            ),
          ),
          const SizedBox(height: HcSpace.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  c.type.label,
                  style: HcText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: HcSpace.sm),
              Text(
                '${item.clampedProgress} / ${c.targetValue}',
                style: HcText.caption,
              ),
            ],
          ),
          if (item.canClaim) ...[
            const SizedBox(height: HcSpace.md),
            HcButton(
              label: 'Claim +${c.xpReward} XP',
              loading: busy,
              onPressed: busy ? null : onClaim,
            ),
          ] else if (item.isClaimed) ...[
            const SizedBox(height: HcSpace.sm),
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: HcColors.success,
                ),
                const SizedBox(width: 6),
                Text(
                  'Claimed',
                  style: HcText.caption.copyWith(color: HcColors.success),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
