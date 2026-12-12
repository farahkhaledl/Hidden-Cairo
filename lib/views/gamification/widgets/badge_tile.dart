import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_motion.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../models/gamification/badge.dart';
import 'gamification_icons.dart';

/// Ornamental badge grid tile with tactile press scale, earned vs. locked
/// status, and tier-colored aura.
class BadgeTile extends StatefulWidget {
  const BadgeTile({super.key, required this.userBadge, required this.onTap});

  final UserBadge userBadge;
  final VoidCallback onTap;

  @override
  State<BadgeTile> createState() => _BadgeTileState();
}

class _BadgeTileState extends State<BadgeTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final badge = widget.userBadge.badge;
    final earned = widget.userBadge.isEarned;
    final tierColor = GamificationVisuals.colorForTier(badge.tier);
    final reduced = HcMotion.reduced(context);

    return AnimatedScale(
      scale: (!reduced && _pressed) ? 0.96 : 1.0,
      duration: HcMotion.fast,
      curve: HcMotion.enter,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(HcRadii.card),
          onHighlightChanged: (v) {
            if (_pressed != v) setState(() => _pressed = v);
          },
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          child: AnimatedContainer(
            duration: HcMotion.of(context, HcMotion.fast),
            padding: const EdgeInsets.all(HcSpace.md),
            decoration: BoxDecoration(
              color:
                  earned
                      ? HcColors.plum.withValues(alpha: 0.90)
                      : HcColors.plumDeep.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(HcRadii.card),
              border: Border.all(
                color:
                    widget.userBadge.isPinned
                        ? HcColors.gold
                        : earned
                        ? tierColor.withValues(alpha: 0.65)
                        : HcColors.goldHairline.withValues(alpha: 0.4),
                width: widget.userBadge.isPinned ? 1.8 : 1,
              ),
              boxShadow:
                  widget.userBadge.isPinned
                      ? [
                        BoxShadow(
                          color: HcColors.gold.withValues(alpha: 0.22),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ]
                      : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            earned
                                ? tierColor.withValues(alpha: 0.16)
                                : HcColors.plumRaised.withValues(alpha: 0.5),
                        border: Border.all(
                          color: earned ? tierColor : HcColors.sandMuted,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        earned
                            ? GamificationVisuals.iconForKey(badge.iconKey)
                            : Icons.lock_outline_rounded,
                        color: earned ? tierColor : HcColors.sandMuted,
                        size: 28,
                      ),
                    ),
                    if (widget.userBadge.isPinned)
                      Positioned(
                        right: -4,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: HcColors.gold,
                          ),
                          child: const Icon(
                            Icons.push_pin_rounded,
                            size: 12,
                            color: HcColors.plumDeep,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: HcSpace.sm),
                Text(
                  badge.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: HcText.bodyStrong.copyWith(
                    color: earned ? HcColors.ivory : HcColors.sandMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  badge.tier.label.toUpperCase(),
                  style: HcText.caption.copyWith(
                    color: earned ? tierColor : HcColors.sandMuted,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
