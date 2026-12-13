import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/collection_controller.dart';
import '../../controllers/collection_scope.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../providers/collection_view_providers.dart';
import '../quests/quest_list_screen.dart' show QuestScaffoldBody;
import 'widgets/collection_widgets.dart';

/// Page 3 (Member 4): My Cairo Collection, the module's home.
///
/// Progress, filters and sorting all read the live [CollectionController],
/// so a finished quest or a saved landmark shows up immediately.
class MyCairoCollectionScreen extends ConsumerStatefulWidget {
  const MyCairoCollectionScreen({
    super.key,
    this.embedded = false,
    this.initialFilter = CollectionFilter.all,
  });

  /// True inside the bottom-tab shell (no back button).
  final bool embedded;
  final CollectionFilter initialFilter;

  @override
  ConsumerState<MyCairoCollectionScreen> createState() =>
      _MyCairoCollectionScreenState();
}

class _MyCairoCollectionScreenState
    extends ConsumerState<MyCairoCollectionScreen> {
  @override
  void initState() {
    super.initState();
    // A caller (e.g. the Discovered tile) can open a specific filter.
    if (widget.initialFilter != CollectionFilter.all) {
      Future.microtask(
        () => ref
            .read(collectionFilterProvider.notifier)
            .select(widget.initialFilter),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.collection;
    final filter = ref.watch(collectionFilterProvider);
    final sort = ref.watch(collectionSortProvider);
    final visible = c.visibleLocations(filter, sort);

    final Widget content;
    if (!c.hasLoaded && c.isLoading) {
      content = const CollectionLoading();
    } else {
      content = RefreshIndicator(
        color: HcColors.gold,
        backgroundColor: HcColors.plum,
        onRefresh: c.load,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            HcSpace.lg,
            HcSpace.sm,
            HcSpace.lg,
            HcSpace.xxl,
          ),
          itemCount: 1 + (visible.isEmpty ? 1 : visible.length),
          separatorBuilder: (_, __) => const SizedBox(height: HcSpace.md),
          itemBuilder: (context, i) {
            if (i == 0) {
              return _Header(
                controller: c,
                filter: filter,
                sort: sort,
                onFilter: ref.read(collectionFilterProvider.notifier).select,
                onSort: ref.read(collectionSortProvider.notifier).select,
              );
            }
            if (visible.isEmpty) {
              return _EmptyFilter(
                filter: filter,
                onShowAll:
                    () => ref
                        .read(collectionFilterProvider.notifier)
                        .select(CollectionFilter.all),
              );
            }
            final location = visible[i - 1];
            final discovery = c.discoveryFor(location.id);
            return HcEntrance(
              index: i,
              child: CollectionLocationCard(
                location: location,
                onTap: () => CollectionNav.details(context, location),
                footer: Row(
                  children: [
                    Expanded(
                      child: Text(
                        discovery == null
                            ? 'Complete its quest to discover it'
                            : 'Discovered ${HcDateFormat.long(discovery.discoveredAt)}',
                        style: HcText.caption.copyWith(
                          color:
                              discovery == null
                                  ? HcColors.sandMuted
                                  : HcColors.success,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: HcColors.goldLight,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading:
            !widget.embedded && Navigator.of(context).canPop()
                ? IconButton(
                  tooltip: 'Back',
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: HcColors.ivory,
                    size: 20,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                )
                : null,
        title: const Text('Collection'),
        actions: [
          if (!widget.embedded) const CollectionHomeButton(),
          IconButton(
            tooltip: 'Photo memories',
            icon: const Icon(
              Icons.photo_library_outlined,
              color: HcColors.gold,
            ),
            onPressed: () => CollectionNav.photos(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: QuestScaffoldBody(child: content),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.controller,
    required this.filter,
    required this.sort,
    required this.onFilter,
    required this.onSort,
  });

  final CollectionController controller;
  final CollectionFilter filter;
  final CollectionSort sort;
  final ValueChanged<CollectionFilter> onFilter;
  final ValueChanged<CollectionSort> onSort;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final percent = (c.progress * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('My Cairo Collection', style: HcText.title),
        const SizedBox(height: 4),
        Text(
          'Every landmark you uncover is kept here, with its story and your '
          'own memories.',
          style: HcText.body,
        ),
        const SizedBox(height: HcSpace.md),
        CollectionLoadError(controller: c),
        HcCard(
          translucent: true,
          blur: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('COLLECTION PROGRESS', style: HcText.eyebrow),
                  const Spacer(),
                  Text(
                    '$percent%',
                    style: HcText.label.copyWith(color: HcColors.goldLight),
                  ),
                ],
              ),
              const SizedBox(height: HcSpace.sm),
              Text(
                '${c.discoveredCount} of ${c.totalCount} locations discovered',
                style: HcText.bodyStrong,
              ),
              const SizedBox(height: 2),
              Text(
                '${c.unlockedStoryCount} of ${c.totalCount} stories unlocked',
                style: HcText.caption,
              ),
              const SizedBox(height: HcSpace.sm),
              Semantics(
                label: 'Collection progress',
                value: '${c.discoveredCount} of ${c.totalCount}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: c.progress,
                    minHeight: 7,
                    backgroundColor: HcColors.plumRaised,
                    color: HcColors.gold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: HcSpace.md),
        Row(
          children: [
            Expanded(
              child: CollectionStatTile(
                icon: Icons.verified_rounded,
                value: '${c.discoveredCount}/${c.totalCount}',
                label: 'Discovered',
                onTap: () => CollectionNav.discovered(context),
              ),
            ),
            const SizedBox(width: HcSpace.sm),
            Expanded(
              child: CollectionStatTile(
                icon: Icons.favorite_rounded,
                value: '${c.savedCount}',
                label: 'Saved',
                onTap: () => CollectionNav.saved(context),
              ),
            ),
            const SizedBox(width: HcSpace.sm),
            Expanded(
              child: CollectionStatTile(
                icon: Icons.photo_camera_rounded,
                value: '${c.photoCount}',
                label: 'Photo memories',
                onTap: () => CollectionNav.photos(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: HcSpace.md),
        _ChipRow<CollectionFilter>(
          values: CollectionFilter.values,
          selected: filter,
          label: (f) => f.label,
          onSelected: onFilter,
        ),
        const SizedBox(height: HcSpace.sm),
        Row(
          children: [
            Text('Sort', style: HcText.caption),
            const SizedBox(width: HcSpace.sm),
            Expanded(
              child: _ChipRow<CollectionSort>(
                values: CollectionSort.values,
                selected: sort,
                label: (s) => s.label,
                onSelected: onSort,
                dense: true,
              ),
            ),
          ],
        ),
        HcSectionLabel(filter.label),
      ],
    );
  }
}

class _ChipRow<T> extends StatelessWidget {
  const _ChipRow({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.dense = false,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  final bool dense;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final v in values) ...[
          ChoiceChip(
            label: Text(label(v)),
            selected: v == selected,
            onSelected: (_) => onSelected(v),
            showCheckmark: false,
            visualDensity: dense ? VisualDensity.compact : null,
            selectedColor: HcColors.gold.withValues(alpha: 0.85),
            backgroundColor: HcColors.plum,
            side: const BorderSide(color: HcColors.goldBorder),
            labelStyle: HcText.label.copyWith(
              color: v == selected ? HcColors.plumDeep : HcColors.goldLight,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(HcRadii.button),
            ),
          ),
          const SizedBox(width: HcSpace.sm),
        ],
      ],
    ),
  );
}

class _EmptyFilter extends StatelessWidget {
  const _EmptyFilter({required this.filter, required this.onShowAll});
  final CollectionFilter filter;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final (icon, title, message) = switch (filter) {
      CollectionFilter.discovered => (
        Icons.travel_explore_rounded,
        'Nothing discovered yet',
        'Complete a quest at any landmark and it will appear here.',
      ),
      CollectionFilter.undiscovered => (
        Icons.emoji_events_rounded,
        'Everything discovered',
        'You have uncovered all seven landmarks. Well done, explorer.',
      ),
      CollectionFilter.saved => (
        Icons.favorite_border_rounded,
        'No saved locations',
        'Tap the heart on any landmark to keep it for later.',
      ),
      CollectionFilter.all => (
        Icons.account_balance_rounded,
        'No landmarks',
        'No landmarks are available right now.',
      ),
    };
    return CollectionEmptyState(
      icon: icon,
      title: title,
      message: message,
      actionLabel: filter == CollectionFilter.all ? null : 'Show all locations',
      onAction: filter == CollectionFilter.all ? null : onShowAll,
    );
  }
}
