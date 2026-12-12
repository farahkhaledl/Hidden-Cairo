import 'package:flutter/material.dart';

import '../../controllers/collection_scope.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/hc_button.dart';
import '../quests/widgets/quest_widgets.dart';
import 'widgets/collection_widgets.dart';

/// Page 4 (Member 4): Discovered Locations, only what this explorer has
/// discovered, newest first.
class DiscoveredLocationsScreen extends StatelessWidget {
  const DiscoveredLocationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.collection;
    final locations = c.discoveredLocations;

    final Widget body;
    if (!c.hasLoaded && c.isLoading) {
      body = const CollectionLoading();
    } else {
      body = RefreshIndicator(
        color: HcColors.gold,
        backgroundColor: HcColors.plum,
        onRefresh: c.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            HcSpace.lg,
            HcSpace.sm,
            HcSpace.lg,
            HcSpace.xxl,
          ),
          children: [
            Text('Discovered Locations', style: HcText.title),
            const SizedBox(height: 4),
            Text(
              '${c.discoveredCount} of ${c.totalCount} landmarks uncovered.',
              style: HcText.body,
            ),
            const SizedBox(height: HcSpace.md),
            CollectionLoadError(controller: c),
            if (locations.isEmpty)
              CollectionEmptyState(
                icon: Icons.travel_explore_rounded,
                title: 'No discoveries yet',
                message:
                    'Complete a quest at a landmark and it will be added here '
                    'with its story and your discovery date.',
                actionLabel: 'Browse Quests',
                onAction:
                    () => Navigator.of(context).pushNamed(AppRoutes.quests),
              )
            else
              for (var i = 0; i < locations.length; i++) ...[
                if (i > 0) const SizedBox(height: HcSpace.md),
                HcEntrance(
                  index: i,
                  child: _DiscoveredCard(locationId: locations[i].id),
                ),
              ],
          ],
        ),
      );
    }

    return QuestScaffold(
      title: 'Discovered',
      actions: const [CollectionHomeButton()],
      body: body,
    );
  }
}

class _DiscoveredCard extends StatelessWidget {
  const _DiscoveredCard({required this.locationId});
  final String locationId;

  @override
  Widget build(BuildContext context) {
    final c = context.collection;
    final location = c.locationById(locationId)!;
    final discovery = c.discoveryFor(locationId);
    final quest = c.completedQuestFor(locationId);
    return CollectionLocationCard(
      location: location,
      onTap: () => CollectionNav.details(context, location),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (discovery != null)
            CollectionInfoRow(
              icon: Icons.event_rounded,
              label: 'Discovered',
              value: HcDateFormat.long(discovery.discoveredAt),
            ),
          CollectionInfoRow(
            icon: Icons.flag_rounded,
            label: 'Quest',
            value: quest?.title ?? 'Discovered by check-in',
          ),
          const SizedBox(height: HcSpace.sm),
          Row(
            children: [
              Expanded(
                child: HcButton(
                  label: 'Story',
                  icon: Icons.menu_book_rounded,
                  variant: HcButtonVariant.outline,
                  onPressed: () => CollectionNav.story(context, location),
                ),
              ),
              const SizedBox(width: HcSpace.sm),
              Expanded(
                child: HcButton(
                  label: 'Details',
                  icon: Icons.verified_outlined,
                  variant: HcButtonVariant.outline,
                  onPressed: () => CollectionNav.discovery(context, location),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
