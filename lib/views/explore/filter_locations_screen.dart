import 'package:flutter/material.dart';

import '../../core/constants/cairo_locations.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/location.dart';
import '../profile/widgets/profile_backdrop.dart';

/// Multi-category Filter Locations page using centralized [CairoLocations] data.
class FilterLocationsScreen extends StatefulWidget {
  const FilterLocationsScreen({
    super.key,
    this.initialCategories = const <LocationCategory>{},
    this.returnOnApply = false,
  });

  final Set<LocationCategory> initialCategories;

  /// When true (e.g. launched from Search), tapping Apply returns the chosen
  /// categories to the caller. Otherwise updates the results list in place.
  final bool returnOnApply;

  @override
  State<FilterLocationsScreen> createState() => _FilterLocationsScreenState();
}

class _FilterLocationsScreenState extends State<FilterLocationsScreen> {
  late final Set<LocationCategory> _draftCategories = Set<LocationCategory>.from(
    widget.initialCategories,
  );
  late Set<LocationCategory> _appliedCategories = Set<LocationCategory>.from(
    widget.initialCategories,
  );

  List<Location> get _results {
    if (_appliedCategories.isEmpty) return CairoLocations.all;
    return CairoLocations.all
        .where((location) => _appliedCategories.contains(location.category))
        .toList();
  }

  void _toggleCategory(LocationCategory category) {
    setState(() {
      if (_draftCategories.contains(category)) {
        _draftCategories.remove(category);
      } else {
        _draftCategories.add(category);
      }
    });
  }

  void _applyFilters() {
    final next = Set<LocationCategory>.from(_draftCategories);
    if (widget.returnOnApply) {
      Navigator.of(context).pop(next);
      return;
    }
    setState(() => _appliedCategories = next);
  }

  void _resetFilters() {
    setState(() {
      _draftCategories.clear();
      _appliedCategories.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(
            context,
          ).pop(widget.returnOnApply ? _appliedCategories : null);
        }
      },
      child: Scaffold(
        backgroundColor: HcColors.night,
        extendBodyBehindAppBar: true,
        appBar: AppBar(title: const Text('Filter Locations')),
        body: ProfileBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    HcSpace.lg,
                    HcSpace.md,
                    HcSpace.lg,
                    HcSpace.xxl,
                  ),
                  children: [
                    HcCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text('CATEGORIES', style: HcText.eyebrow),
                              const Spacer(),
                              Text(
                                _draftCategories.isEmpty
                                    ? 'All selected'
                                    : '${_draftCategories.length} selected',
                                style: HcText.caption.copyWith(
                                  color: HcColors.goldLight,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: HcSpace.sm),
                          Text(
                            'Select one or more categories to refine the landmarks.',
                            style: HcText.body,
                          ),
                          const SizedBox(height: HcSpace.md),
                          Wrap(
                            spacing: HcSpace.sm,
                            runSpacing: HcSpace.sm,
                            children: [
                              for (final category in LocationCategory.values)
                                _CategoryFilterChip(
                                  label: category.label,
                                  selected: _draftCategories.contains(category),
                                  onSelected: () => _toggleCategory(category),
                                ),
                            ],
                          ),
                          const SizedBox(height: HcSpace.lg),
                          Row(
                            children: [
                              Expanded(
                                child: HcButton(
                                  label: 'Reset Filters',
                                  variant: HcButtonVariant.outline,
                                  onPressed:
                                      _draftCategories.isEmpty &&
                                              _appliedCategories.isEmpty
                                          ? null
                                          : _resetFilters,
                                ),
                              ),
                              const SizedBox(width: HcSpace.md),
                              Expanded(
                                child: HcButton(
                                  label: 'Apply Filters',
                                  onPressed: _applyFilters,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: HcSpace.lg),
                    Row(
                      children: [
                        Text(
                          results.length == 1
                              ? '1 MATCHING LANDMARK'
                              : '${results.length} MATCHING LANDMARKS',
                          style: HcText.eyebrow,
                        ),
                      ],
                    ),
                    const SizedBox(height: HcSpace.sm),
                    for (var i = 0; i < results.length; i++)
                      HcEntrance(
                        key: ValueKey(
                          '${results[i].id}-${_appliedCategories.length}',
                        ),
                        index: i,
                        child: _FilteredLocationCard(
                          location: results[i],
                          onTap:
                              () => Navigator.of(context).pushNamed(
                                AppRoutes.locationDetails,
                                arguments: results[i],
                              ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryFilterChip extends StatelessWidget {
  const _CategoryFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: HcColors.gold,
      backgroundColor: HcColors.plumRaised,
      checkmarkColor: HcColors.plumDeep,
      labelStyle: HcText.label.copyWith(
        color: selected ? HcColors.plumDeep : HcColors.ivory,
      ),
      side: BorderSide(
        color: selected ? HcColors.goldLight : HcColors.goldHairline,
      ),
    );
  }
}

class _FilteredLocationCard extends StatelessWidget {
  const _FilteredLocationCard({required this.location, required this.onTap});

  final Location location;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mapRel =
        CairoLocations.mapPositions[location.id] ?? const Offset(0.5, 0.5);

    return Padding(
      padding: const EdgeInsets.only(bottom: HcSpace.md),
      child: HcCard(
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(HcRadii.card),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(HcSpace.md),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(HcRadii.field),
                    child: SizedBox(
                      width: 68,
                      height: 76,
                      child: Image.asset(
                        location.image,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (_, __, ___) => Image.asset(
                              CairoLocations.mapImageAsset,
                              fit: BoxFit.cover,
                              alignment: Alignment(
                                mapRel.dx * 2 - 1,
                                mapRel.dy * 2 - 1,
                              ),
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(width: HcSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: HcColors.plumRaised,
                            borderRadius: BorderRadius.circular(HcRadii.button),
                            border: Border.all(color: HcColors.goldHairline),
                          ),
                          child: Text(
                            location.category.label.toUpperCase(),
                            style: HcText.eyebrow.copyWith(fontSize: 9.5),
                          ),
                        ),
                        const SizedBox(height: HcSpace.xs),
                        Text(
                          location.name,
                          style: HcText.headline.copyWith(
                            fontSize: 18,
                            color: HcColors.ivory,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          location.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HcText.caption,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: HcColors.gold),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
