import 'package:flutter/material.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_motion.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../models/gamification/achievement.dart';
import 'gamification_icons.dart';

/// Card displaying an achievement's icon, description, progress bar, and XP reward.
class AchievementCard extends StatelessWidget {
  const AchievementCard({super.key, required this.item});

  final UserAchievement item;

  @override
  Widget build(BuildContext context) {
    final ach = item.achievement;
    final unlocked = item.isUnlocked;

    return HcCard(
      translucent: true,
      blur: false,
      padding: const EdgeInsets.all(HcSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color:
                  unlocked
                      ? HcColors.gold.withValues(alpha: 0.2)
                      : HcColors.plumRaised,
              border: Border.all(
                color: unlocked ? HcColors.gold : HcColors.goldHairline,
              ),
            ),
            child: Icon(
              GamificationVisuals.iconForKey(ach.iconKey),
              color: unlocked ? HcColors.goldLight : HcColors.sandMuted,
            ),
          ),
          const SizedBox(width: HcSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(ach.title, style: HcText.bodyStrong)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color:
                            unlocked
                                ? HcColors.success.withValues(alpha: 0.18)
                                : HcColors.gold.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color:
                              unlocked
                                  ? HcColors.success.withValues(alpha: 0.5)
                                  : HcColors.goldHairline,
                        ),
                      ),
                      child: Text(
                        unlocked ? 'Unlocked' : '+${ach.xpReward} XP',
                        style: HcText.caption.copyWith(
                          color:
                              unlocked ? HcColors.success : HcColors.goldLight,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(ach.description, style: HcText.caption),
                const SizedBox(height: HcSpace.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: item.progressFraction),
                    duration: HcMotion.of(
                      context,
                      const Duration(milliseconds: 420),
                    ),
                    curve: HcMotion.emphasized,
                    builder:
                        (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 6,
                          backgroundColor: HcColors.plumRaised,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            unlocked ? HcColors.success : HcColors.gold,
                          ),
                        ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      ach.category.label,
                      style: HcText.caption.copyWith(color: HcColors.sandMuted),
                    ),
                    Text(
                      '${item.clampedProgress} / ${ach.targetValue}',
                      style: HcText.caption,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
