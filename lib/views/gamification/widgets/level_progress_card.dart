import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_motion.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../models/gamification/badge.dart';
import '../../../models/gamification/xp_progress.dart';
import 'gamification_icons.dart';

/// Compact or full-size Level & XP progress card.
///
/// Reused on [ExplorerDashboardScreen], [XpLevelProgressScreen], and injected
/// into Member 1's `ProfileScreen` via `ProfileSlot.header`.
class LevelProgressCard extends StatelessWidget {
  const LevelProgressCard({
    super.key,
    required this.levelInfo,
    this.pinnedBadge,
    this.onTap,
    this.compact = false,
  });

  final LevelInfo levelInfo;
  final UserBadge? pinnedBadge;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final content = HcCard(
      translucent: true,
          blur: false,
      padding: EdgeInsets.all(compact ? HcSpace.md : HcSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: compact ? 44 : 54,
                height: compact ? 44 : 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: HcColors.goldButton,
                  boxShadow: [
                    BoxShadow(
                      color: HcColors.gold.withValues(alpha: 0.28),
                      blurRadius: 12,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: AnimatedSwitcher(
                  duration: HcMotion.of(context, HcMotion.fast),
                  child: Text(
                    '${levelInfo.level}',
                    key: ValueKey<int>(levelInfo.level),
                    style: (compact ? HcText.headline : HcText.title).copyWith(
                      color: HcColors.plumDeep,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: HcSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Level ${levelInfo.level} · ${levelInfo.title}',
                      style: compact ? HcText.bodyStrong : HcText.headline,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${levelInfo.totalXp} XP total · ${levelInfo.xpRemaining} XP to Level ${levelInfo.level + 1}',
                      style: HcText.caption,
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: HcColors.gold,
                ),
            ],
          ),
          const SizedBox(height: HcSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: levelInfo.progress),
              duration: HcMotion.of(
                context,
                const Duration(milliseconds: 460),
              ),
              curve: HcMotion.emphasized,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 8,
                backgroundColor: HcColors.plumRaised,
                valueColor: const AlwaysStoppedAnimation<Color>(HcColors.gold),
              ),
            ),
          ),
          const SizedBox(height: HcSpace.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${levelInfo.xpIntoLevel} / ${levelInfo.xpNeededForNextLevel} XP',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HcText.caption,
                ),
              ),
              if (pinnedBadge != null) ...[
                const SizedBox(width: HcSpace.sm),
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        GamificationVisuals.iconForKey(
                          pinnedBadge!.badge.iconKey,
                        ),
                        size: 14,
                        color: GamificationVisuals.colorForTier(
                          pinnedBadge!.badge.tier,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          pinnedBadge!.badge.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HcText.caption.copyWith(
                            color: HcColors.goldLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(HcRadii.card),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap!();
        },
        child: content,
      ),
    );
  }
}
