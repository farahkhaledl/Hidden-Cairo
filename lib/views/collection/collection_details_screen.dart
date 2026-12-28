import 'package:flutter/material.dart';

import '../../controllers/collection_scope.dart';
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
import 'widgets/photo_memory_image.dart';

/// Page 7 (Member 4): Collection Details, one landmark opened like a
/// collectible page of the explorer's discovery journal.
class CollectionDetailsScreen extends StatelessWidget {
  const CollectionDetailsScreen({super.key, required this.location});

  final Location location;

  @override
  Widget build(BuildContext context) {
    final c = context.collection;
    final story = CairoHistory.byLocationId(location.id);
    final discovery = c.discoveryFor(location.id);
    final discovered = discovery != null;
    final quest = c.completedQuestFor(location.id);
    final photos = c.photosFor(location.id);
    final saved = c.isSaved(location.id);
    var i = 0;
    Widget enter(Widget child) => HcEntrance(index: i++, child: child);

    return QuestScaffold(
      title: location.name,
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
                  aspectRatio: 16 / 10,
                  dim: !discovered,
                ),
                Positioned(
                  left: HcSpace.md,
                  bottom: HcSpace.md,
                  child: DiscoveryChip(discovered: discovered),
                ),
                if (saved)
                  const Positioned(
                    right: HcSpace.md,
                    bottom: HcSpace.md,
                    child: QuestChip(
                      label: 'Saved',
                      icon: Icons.favorite_rounded,
                      color: HcColors.goldLight,
                      filled: true,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: HcSpace.lg),
          enter(Text('COLLECTION ENTRY', style: HcText.eyebrow)),
          const SizedBox(height: HcSpace.xs),
          enter(Text(location.name, style: HcText.title)),
          if (story != null) ...[
            const SizedBox(height: HcSpace.xs),
            enter(
              Text(
                '${story.era} · ${story.period}',
                style: HcText.label.copyWith(color: HcColors.sand),
              ),
            ),
          ],
          const SizedBox(height: HcSpace.md),
          enter(const HcOrnamentDivider()),
          const SizedBox(height: HcSpace.md),
          enter(
            HcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('HISTORICAL SUMMARY', style: HcText.eyebrow),
                  const SizedBox(height: HcSpace.sm),
                  Text(
                    story?.summary ?? location.description,
                    style: HcText.body,
                  ),
                ],
              ),
            ),
          ),
          const HcSectionLabel('Your journal'),
          enter(
            HcCard(
              child: Column(
                children: [
                  CollectionInfoRow(
                    icon:
                        discovered
                            ? Icons.verified_rounded
                            : Icons.lock_outline_rounded,
                    label: 'Discovery status',
                    value: discovered ? 'Discovered' : 'Not discovered yet',
                    valueColor:
                        discovered ? HcColors.success : HcColors.sandMuted,
                  ),
                  CollectionInfoRow(
                    icon: Icons.event_rounded,
                    label: 'Discovery date',
                    value:
                        discovered
                            ? HcDateFormat.long(discovery.discoveredAt)
                            : 'Complete a quest here to discover it',
                  ),
                  CollectionInfoRow(
                    icon:
                        saved
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                    label: 'Saved',
                    value: saved ? 'Saved for later' : 'Not saved',
                  ),
                  CollectionInfoRow(
                    icon: Icons.flag_rounded,
                    label: 'Quest',
                    value:
                        quest != null
                            ? '${quest.title} (completed)'
                            : c.questsAt(location.id).isEmpty
                            ? 'No quest at this landmark yet'
                            : '${c.questsAt(location.id).first.title} (not completed)',
                  ),
                ],
              ),
            ),
          ),
          HcSectionLabel('Photo memories (${photos.length})'),
          enter(
            photos.isEmpty
                ? CollectionEmptyState(
                  icon: Icons.photo_camera_outlined,
                  title: 'No photos here yet',
                  message:
                      'Add a photo of ${location.name} to keep your own '
                      'memory of it.',
                  actionLabel: 'Add a photo',
                  onAction:
                      () => CollectionNav.photos(context, location: location),
                )
                : SizedBox(
                  height: 110,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: photos.length,
                    separatorBuilder:
                        (_, __) => const SizedBox(width: HcSpace.sm),
                    itemBuilder:
                        (context, index) => AspectRatio(
                          aspectRatio: 1,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(HcRadii.field),
                            onTap:
                                () => CollectionNav.photos(
                                  context,
                                  location: location,
                                ),
                            child: PhotoMemoryImage(photo: photos[index]),
                          ),
                        ),
                  ),
                ),
          ),
          const SizedBox(height: HcSpace.lg),
          enter(
            HcButton(
              label: 'Read the Historical Story',
              icon: Icons.menu_book_rounded,
              trailingArrow: true,
              onPressed: () => CollectionNav.story(context, location),
            ),
          ),
          const SizedBox(height: HcSpace.sm),
          enter(
            HcButton(
              label: 'Discovery Details',
              icon: Icons.verified_outlined,
              variant: HcButtonVariant.outline,
              onPressed: () => CollectionNav.discovery(context, location),
            ),
          ),
          const SizedBox(height: HcSpace.sm),
          enter(
            HcButton(
              label: saved ? 'Remove from Saved' : 'Save for Later',
              icon:
                  saved
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
              variant: HcButtonVariant.outline,
              onPressed: () => toggleSavedLocation(context, location),
            ),
          ),
          const SizedBox(height: HcSpace.sm),
          enter(
            HcButton(
              label: 'View on Map & Details',
              icon: Icons.place_outlined,
              variant: HcButtonVariant.outline,
              onPressed: () => CollectionNav.locationDetails(context, location),
            ),
          ),
          if (!discovered) ...[
            const SizedBox(height: HcSpace.sm),
            enter(
              HcButton(
                label: 'Start a Quest Here',
                icon: Icons.flag_outlined,
                variant: HcButtonVariant.outline,
                onPressed:
                    () => Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.quests, arguments: location),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
