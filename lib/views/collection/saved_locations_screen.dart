import 'package:flutter/material.dart';

import '../../controllers/collection_scope.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/hc_button.dart';
import '../../models/location.dart';
import '../quests/widgets/quest_widgets.dart';
import 'widgets/collection_widgets.dart';

/// Page 5 (Member 4): Saved Locations. The same saved set Member 2's heart
/// on Location Details uses, kept in Supabase so it survives restarts.
class SavedLocationsScreen extends StatelessWidget {
  const SavedLocationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.collection;
    final locations = c.savedLocations;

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
            Text('Saved Locations', style: HcText.title),
            const SizedBox(height: 4),
            Text('Landmarks you want to explore later.', style: HcText.body),
            const SizedBox(height: HcSpace.md),
            CollectionLoadError(controller: c),
            if (locations.isEmpty)
              CollectionEmptyState(
                icon: Icons.favorite_border_rounded,
                title: 'Nothing saved yet',
                message:
                    'Tap the heart on any landmark to keep it here for your '
                    'next visit.',
                actionLabel: 'See All Locations',
                onAction: () => Navigator.of(context).maybePop(),
              )
            else
              for (var i = 0; i < locations.length; i++) ...[
                if (i > 0) const SizedBox(height: HcSpace.md),
                HcEntrance(
                  index: i,
                  // Swipe a saved landmark away to remove it (undo available).
                  child: Dismissible(
                    key: ValueKey('saved-${locations[i].id}'),
                    direction: DismissDirection.endToStart,
                    background: const _SwipeDeleteBackground(),
                    onDismissed: (_) => _remove(context, locations[i]),
                    child: _SavedCard(locationId: locations[i].id),
                  ),
                ),
              ],
          ],
        ),
      );
    }

    return QuestScaffold(
      title: 'Saved',
      actions: const [CollectionHomeButton()],
      body: body,
    );
  }
}

Future<void> _remove(BuildContext context, Location location) async {
  final c = CollectionScope.read(context);
  try {
    await c.toggleSaved(location.id);
  } catch (_) {
    // The controller rolls back and exposes the error banner.
    return;
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('${location.name} removed from saved.'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => c.toggleSaved(location.id),
        ),
      ),
    );
}

class _SwipeDeleteBackground extends StatelessWidget {
  const _SwipeDeleteBackground();

  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.centerRight,
    padding: const EdgeInsets.only(right: HcSpace.lg),
    decoration: BoxDecoration(
      color: HcColors.error.withValues(alpha: 0.25),
      borderRadius: BorderRadius.circular(HcRadii.card),
    ),
    child: const Icon(Icons.delete_outline_rounded, color: HcColors.error),
  );
}

class _SavedCard extends StatelessWidget {
  const _SavedCard({required this.locationId});
  final String locationId;

  @override
  Widget build(BuildContext context) {
    final c = context.collection;
    final location = c.locationById(locationId)!;
    final savedAt = c.savedAt(locationId);
    return CollectionLocationCard(
      location: location,
      onTap: () => CollectionNav.details(context, location),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (savedAt != null)
            Text('Saved ${HcDateFormat.long(savedAt)}', style: HcText.caption),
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
                  label: 'Location',
                  icon: Icons.place_outlined,
                  variant: HcButtonVariant.outline,
                  onPressed:
                      () => CollectionNav.locationDetails(context, location),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
