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
import '../../models/gamification/badge.dart';
import 'widgets/badge_tile.dart';
import 'widgets/gamification_icons.dart';

/// Page 4 (Member 5): Badges — tiered Cairo badge showcase with detail inspection
/// and profile pinning.
class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key});

  Future<void> _openBadgeSheet(BuildContext context, UserBadge item) async {
    final g = GamificationScope.read(context).gamification;
    final badge = item.badge;
    final tierColor = GamificationVisuals.colorForTier(badge.tier);

    await showModalBottomSheet<void>(
      context: context,
      builder:
          (sheetCtx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                HcSpace.lg,
                HcSpace.sm,
                HcSpace.lg,
                HcSpace.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          item.isEarned
                              ? tierColor.withValues(alpha: 0.18)
                              : HcColors.plumRaised,
                      border: Border.all(
                        color: item.isEarned ? tierColor : HcColors.sandMuted,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      item.isEarned
                          ? GamificationVisuals.iconForKey(badge.iconKey)
                          : Icons.lock_outline_rounded,
                      color: item.isEarned ? tierColor : HcColors.sandMuted,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: HcSpace.md),
                  Text(badge.title, style: HcText.headline),
                  const SizedBox(height: 4),
                  Text(
                    '${badge.tier.label.toUpperCase()} BADGE · ${item.isEarned ? 'EARNED' : 'LOCKED'}',
                    style: HcText.caption.copyWith(
                      color: item.isEarned ? tierColor : HcColors.sandMuted,
                    ),
                  ),
                  const SizedBox(height: HcSpace.sm),
                  Text(
                    badge.description,
                    textAlign: TextAlign.center,
                    style: HcText.body,
                  ),
                  const SizedBox(height: HcSpace.lg),
                  if (item.isEarned)
                    HcButton(
                      label:
                          item.isPinned
                              ? 'Unpin from Profile'
                              : 'Pin to Profile',
                      variant:
                          item.isPinned
                              ? HcButtonVariant.outline
                              : HcButtonVariant.gold,
                      onPressed: () async {
                        HapticFeedback.mediumImpact();
                        final wasPinned = item.isPinned;
                        try {
                          await g.pinBadge(wasPinned ? null : badge.id);
                          if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                          if (context.mounted) {
                            HcFeedback.success(
                              context,
                              wasPinned
                                  ? '${badge.title} unpinned from profile.'
                                  : '${badge.title} pinned to your profile!',
                            );
                          }
                        } on AppException catch (e) {
                          if (context.mounted) {
                            HcFeedback.error(context, e.message);
                          }
                        }
                      },
                    )
                  else
                    const HcButton(
                      label: 'Complete Linked Achievement to Unlock',
                      variant: HcButtonVariant.outline,
                      onPressed: null,
                    ),
                ],
              ),
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gamification;
    final badges = g.badges;

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: GamificationVisuals.maybeBackButton(context),
        title: const Text('Badges'),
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
                  HcCard(
                    translucent: true,
                    blur: false,
                    padding: const EdgeInsets.all(HcSpace.md),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.military_tech_outlined,
                          color: HcColors.gold,
                          size: 32,
                        ),
                        const SizedBox(width: HcSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${g.earnedBadgesCount} of ${badges.length} Earned',
                                style: HcText.headline,
                              ),
                              Text(
                                g.pinnedBadge == null
                                    ? 'Tap an earned badge to pin it on your profile.'
                                    : 'Pinned: ${g.pinnedBadge!.badge.title}',
                                style: HcText.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: HcSpace.md),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: badges.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: HcSpace.sm,
                          mainAxisSpacing: HcSpace.sm,
                          childAspectRatio: 0.92,
                        ),
                    itemBuilder:
                        (context, index) => HcEntrance(
                          index: index,
                          child: BadgeTile(
                            userBadge: badges[index],
                            onTap:
                                () => _openBadgeSheet(context, badges[index]),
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
