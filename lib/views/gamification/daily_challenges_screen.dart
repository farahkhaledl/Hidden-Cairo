import 'package:flutter/material.dart';

import '../../controllers/gamification_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/gamification/daily_challenge.dart';
import 'widgets/gamification_icons.dart';

/// Page 6 (Member 5): Daily Challenges — today's active missions with live
/// progress bars and one-tap XP claiming.
class DailyChallengesScreen extends StatelessWidget {
  const DailyChallengesScreen({super.key});

  String _timeUntilMidnight() {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final diff = tomorrow.difference(now);
    final h = diff.inHours;
    final m = diff.inMinutes.remainder(60);
    return '${h}h ${m}m left today';
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gamification;
    final challenges = g.dailyChallenges;

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Daily Challenges')),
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
                  HcCard(
                    translucent: true,
                    padding: const EdgeInsets.all(HcSpace.md),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          color: HcColors.gold,
                          size: 28,
                        ),
                        const SizedBox(width: HcSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Today’s Missions', style: HcText.headline),
                              Text(_timeUntilMidnight(), style: HcText.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: HcSpace.md),

                  if (challenges.isEmpty)
                    HcCard(
                      translucent: true,
                      padding: const EdgeInsets.all(HcSpace.lg),
                      child: Text(
                        'No daily challenges available right now. Pull to refresh.',
                        textAlign: TextAlign.center,
                        style: HcText.body,
                      ),
                    )
                  else
                    for (final item in challenges) ...[
                      _DailyChallengeCard(
                        item: item,
                        busy: g.isMutating,
                        onClaim: () async {
                          try {
                            await g.claimDailyChallenge(item.challenge.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Claimed +${item.challenge.xpReward} XP!',
                                  ),
                                ),
                              );
                            }
                          } on AppException catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.message)),
                              );
                            }
                          }
                        },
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

class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard({
    required this.item,
    required this.busy,
    required this.onClaim,
  });

  final UserDailyChallenge item;
  final bool busy;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final c = item.challenge;
    return HcCard(
      translucent: true,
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
              Text(
                '+${c.xpReward} XP',
                style: HcText.bodyStrong.copyWith(color: HcColors.goldLight),
              ),
            ],
          ),
          const SizedBox(height: HcSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: item.progressFraction,
              minHeight: 7,
              backgroundColor: HcColors.plumRaised,
              valueColor: AlwaysStoppedAnimation<Color>(
                item.isCompleted ? HcColors.success : HcColors.gold,
              ),
            ),
          ),
          const SizedBox(height: HcSpace.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(c.type.label, style: HcText.caption),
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

