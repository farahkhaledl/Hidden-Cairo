import 'package:flutter/material.dart';

import '../../controllers/collection_scope.dart';
import '../../controllers/gamification_scope.dart';
import '../../core/constants/cairo_history.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/location.dart';
import '../quests/widgets/quest_widgets.dart';
import 'widgets/collection_widgets.dart';

/// Page 2 (Member 4): Discovery Details.
///
/// Shows whether a landmark is discovered or still locked, when and through
/// which quest, and the rewards Members 3 and 5 recorded for it. There is no
/// completion logic here: a finished quest (Member 3) discovers the landmark.
class DiscoveryDetailsScreen extends StatelessWidget {
  const DiscoveryDetailsScreen({super.key, required this.location});

  final Location location;

  @override
  Widget build(BuildContext context) {
    final c = context.collection;
    final story = CairoHistory.byLocationId(location.id);
    final discovery = c.discoveryFor(location.id);
    final discovered = discovery != null;
    final quest = c.completedQuestFor(location.id);
    final openQuests = c.questsAt(location.id);
    final xp = c.rewardXpFor(location.id);
    final hasGamification = GamificationScope.maybeOf(context) != null;
    var i = 0;
    Widget enter(Widget child) => HcEntrance(index: i++, child: child);

    return QuestScaffold(
      title: 'Discovery Details',
      actions: [SaveHeartButton(location: location), const CollectionHomeButton()],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          HcSpace.lg,
          HcSpace.md,
          HcSpace.lg,
          HcSpace.xxl,
        ),
        children: [
          enter(
            Stack(
              children: [
                LandmarkImage(
                  location: location,
                  aspectRatio: 16 / 9,
                  dim: !discovered,
                ),
                if (!discovered)
                  const Positioned.fill(
                    child: Center(
                      child: Icon(
                        Icons.lock_rounded,
                        size: 44,
                        color: HcColors.goldLight,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: HcSpace.lg),
          enter(Text(location.name, style: HcText.title)),
          const SizedBox(height: HcSpace.xs),
          enter(
            Row(
              children: [
                const Icon(
                  Icons.place_outlined,
                  size: 17,
                  color: HcColors.gold,
                ),
                const SizedBox(width: HcSpace.xs),
                Expanded(
                  child: Text(
                    location.address,
                    style: HcText.label.copyWith(color: HcColors.sand),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: HcSpace.md),
          enter(_DiscoveryBadge(discovered: discovered)),
          const SizedBox(height: HcSpace.md),
          enter(
            HcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ABOUT THIS LANDMARK', style: HcText.eyebrow),
                  const SizedBox(height: HcSpace.sm),
                  Text(location.description, style: HcText.body),
                  if (story != null) ...[
                    const SizedBox(height: HcSpace.sm),
                    Text(
                      '${story.era} · ${story.period}',
                      style: HcText.label.copyWith(color: HcColors.goldLight),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const HcSectionLabel('Discovery record'),
          enter(
            HcCard(
              child: Column(
                children: [
                  CollectionInfoRow(
                    icon:
                        discovered
                            ? Icons.verified_rounded
                            : Icons.lock_outline_rounded,
                    label: 'Status',
                    value: discovered ? 'Discovered' : 'Locked',
                    valueColor:
                        discovered ? HcColors.success : HcColors.sandMuted,
                  ),
                  CollectionInfoRow(
                    icon: Icons.event_rounded,
                    label: 'Date of discovery',
                    value:
                        discovered
                            ? HcDateFormat.long(discovery.discoveredAt)
                            : 'Not discovered yet',
                  ),
                  CollectionInfoRow(
                    icon: Icons.flag_rounded,
                    label: 'Completed quest',
                    value:
                        quest != null
                            ? quest.title
                            : discovered
                            ? 'Discovered by check-in'
                            : 'None yet',
                  ),
                ],
              ),
            ),
          ),
          const HcSectionLabel('Rewards'),
          enter(
            HcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (xp > 0)
                    Wrap(
                      spacing: HcSpace.sm,
                      runSpacing: HcSpace.sm,
                      children: [
                        QuestChip(
                          label: '+$xp XP earned',
                          icon: Icons.bolt_rounded,
                          color: HcColors.goldLight,
                          filled: true,
                        ),
                        if (c.storyRewarded(location.id))
                          const QuestChip(
                            label: 'Story unlocked',
                            icon: Icons.menu_book_rounded,
                            color: HcColors.goldLight,
                          ),
                      ],
                    )
                  else
                    Text(
                      discovered
                          ? 'No XP has been recorded for this discovery yet.'
                          : 'Discover this landmark to earn XP and progress '
                              'towards badges.',
                      style: HcText.body,
                    ),
                  if (hasGamification) ...[
                    const SizedBox(height: HcSpace.md),
                    HcButton(
                      label: 'View Badges & Achievements',
                      icon: Icons.military_tech_outlined,
                      variant: HcButtonVariant.outline,
                      onPressed:
                          () =>
                              Navigator.of(context).pushNamed(AppRoutes.badges),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (story != null) ...[
            const HcSectionLabel('Historical highlights'),
            enter(
              HcCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var idx = 0; idx < story.highlights.length; idx++) ...[
                      if (idx > 0) const SizedBox(height: HcSpace.sm),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 7),
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: HcColors.gold,
                            ),
                          ),
                          const SizedBox(width: HcSpace.sm),
                          Expanded(
                            child: Text(
                              story.highlights[idx],
                              style: HcText.body,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: HcSpace.lg),
          if (!discovered && openQuests.isNotEmpty) ...[
            enter(
              HcButton(
                label: 'Start Quest: ${openQuests.first.title}',
                icon: Icons.flag_outlined,
                trailingArrow: true,
                onPressed:
                    () => Navigator.of(context).pushNamed(
                      AppRoutes.questDetails,
                      arguments: openQuests.first.id,
                    ),
              ),
            ),
            const SizedBox(height: HcSpace.sm),
          ],
          if (quest != null) ...[
            enter(
              HcButton(
                label: 'View Quest Results',
                icon: Icons.flag_rounded,
                variant: HcButtonVariant.outline,
                onPressed:
                    () => Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.questResults, arguments: quest.id),
              ),
            ),
            const SizedBox(height: HcSpace.sm),
          ],
          enter(
            HcButton(
              label: 'Read the Historical Story',
              icon: Icons.menu_book_rounded,
              variant:
                  discovered || openQuests.isEmpty
                      ? HcButtonVariant.gold
                      : HcButtonVariant.outline,
              trailingArrow: true,
              onPressed: () => CollectionNav.story(context, location),
            ),
          ),
          const SizedBox(height: HcSpace.sm),
          enter(
            HcButton(
              label: 'Collection Details',
              icon: Icons.collections_bookmark_outlined,
              variant: HcButtonVariant.outline,
              onPressed: () => CollectionNav.details(context, location),
            ),
          ),
          const SizedBox(height: HcSpace.sm),
          enter(
            HcButton(
              label: 'Back to Home',
              icon: Icons.home_rounded,
              variant: HcButtonVariant.outline,
              onPressed: () =>
                  Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ),
        ],
      ),
    );
  }
}

/// Seal shown for the discovery: lit when discovered, dimmed when locked.
class _DiscoveryBadge extends StatelessWidget {
  const _DiscoveryBadge({required this.discovered});
  final bool discovered;

  @override
  Widget build(BuildContext context) {
    final color = discovered ? HcColors.goldLight : HcColors.sandMuted;
    return Semantics(
      container: true,
      label: discovered ? 'Discovery badge earned' : 'Discovery badge locked',
      child: Container(
        padding: const EdgeInsets.all(HcSpace.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(HcRadii.card),
          gradient: LinearGradient(
            colors: [
              (discovered ? HcColors.gold : HcColors.plumRaised).withValues(
                alpha: discovered ? 0.22 : 0.6,
              ),
              HcColors.plum,
            ],
          ),
          border: Border.all(
            color: discovered ? HcColors.goldLight : HcColors.goldHairline,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: HcColors.night.withValues(alpha: 0.5),
                border: Border.all(color: color, width: 1.5),
              ),
              child: Icon(
                discovered
                    ? Icons.workspace_premium_rounded
                    : Icons.lock_outline_rounded,
                color: color,
              ),
            ),
            const SizedBox(width: HcSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    discovered ? 'Landmark Discovered' : 'Landmark Locked',
                    style: HcText.bodyStrong.copyWith(color: color),
                  ),
                  Text(
                    discovered
                        ? 'This landmark is part of your collection.'
                        : 'Finish a quest here to unlock it.',
                    style: HcText.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
