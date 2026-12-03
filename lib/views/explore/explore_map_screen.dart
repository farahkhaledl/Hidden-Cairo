import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../core/constants/cairo_locations.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/pyramid_emblem_3d.dart';
import '../../models/location.dart';
import 'widgets/map_location_marker.dart';

/// Main Home page: full-screen illustrated static map of Historic Cairo with
/// seven interactive antique-gold landmark markers.
class ExploreMapScreen extends StatefulWidget {
  const ExploreMapScreen({
    super.key,
    this.onOpenCategories,
    this.onOpenSearch,
  });

  final VoidCallback? onOpenCategories;
  final VoidCallback? onOpenSearch;

  @override
  State<ExploreMapScreen> createState() => _ExploreMapScreenState();
}

class _ExploreMapScreenState extends State<ExploreMapScreen> {
  static const Size _fallbackImageSize = Size(900, 1600);

  Size _imageSize = _fallbackImageSize;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;

  LocationCategory? _activeFilter;
  bool _showFilterBar = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveMapImageSize();
  }

  void _resolveMapImageSize() {
    final provider = const AssetImage(CairoLocations.mapImageAsset);
    final stream = provider.resolve(createLocalImageConfiguration(context));
    if (identical(stream.key, _imageStream?.key)) return;

    if (_imageStream != null && _imageListener != null) {
      _imageStream!.removeListener(_imageListener!);
    }

    _imageListener = ImageStreamListener((info, _) {
      final decoded = Size(
        info.image.width.toDouble(),
        info.image.height.toDouble(),
      );
      if (mounted && decoded != _imageSize) {
        setState(() => _imageSize = decoded);
      }
    });
    _imageStream = stream..addListener(_imageListener!);
  }

  @override
  void dispose() {
    if (_imageStream != null && _imageListener != null) {
      _imageStream!.removeListener(_imageListener!);
    }
    super.dispose();
  }

  void _openLocation(Location location) {
    Navigator.of(context).pushNamed(
      AppRoutes.locationDetails,
      arguments: location,
    );
  }

  void _openSearch() {
    if (widget.onOpenSearch != null) {
      widget.onOpenSearch!();
    } else {
      Navigator.of(context).pushNamed(AppRoutes.search);
    }
  }

  void _openCategories() {
    if (widget.onOpenCategories != null) {
      widget.onOpenCategories!();
    } else {
      Navigator.of(context).pushNamed(AppRoutes.categories);
    }
  }

  void _openNearbyLocations() {
    Navigator.of(context).pushNamed(AppRoutes.nearby);
  }

  void _openFilterPage() {
    Navigator.of(context).pushNamed(AppRoutes.filter);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HcColors.night,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 2.6,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final containerSize = constraints.biggest;
                  final fitted = applyBoxFit(
                    BoxFit.cover,
                    _imageSize,
                    containerSize,
                  );
                  final baseRect = Alignment.center.inscribe(
                    fitted.destination,
                    Offset.zero & containerSize,
                  );
                  // Ensure the topmost landmark never sits under the top
                  // header bar or gets clipped by the top edge.
                  final topClearance = MediaQuery.paddingOf(context).top + 148.0;
                  final topMarkerY = baseRect.top + 0.165 * baseRect.height;
                  final shiftY = topMarkerY < topClearance
                      ? topClearance - topMarkerY
                      : 0.0;
                  final destRect = baseRect.shift(Offset(0, shiftY));

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fromRect(
                        rect: destRect,
                        child: Image.asset(
                          CairoLocations.mapImageAsset,
                          fit: BoxFit.fill,
                        ),
                      ),
                      if (destRect.top > 0)
                        Positioned(
                          top: destRect.top - 1,
                          left: 0,
                          right: 0,
                          height: 56,
                          child: const IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    HcColors.night,
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      // Dark plum & burgundy atmosphere vignette.
                      const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x9916101A),
                                Color(0x262B1420),
                                Color(0x262B1420),
                                Color(0xB316101A),
                              ],
                              stops: [0.0, 0.24, 0.72, 1.0],
                            ),
                          ),
                        ),
                      ),
                      // Seven separate interactive gold landmark markers.
                      for (var i = 0; i < CairoLocations.all.length; i++)
                        _buildPositionedMarker(
                          CairoLocations.all[i],
                          destRect,
                          index: i,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          // Top Hidden Cairo branding, shortcuts, and optional filter strip.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  HcSpace.md,
                  HcSpace.sm,
                  HcSpace.md,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TopHeaderBar(
                      hasActiveFilter: _activeFilter != null,
                      showFilterBar: _showFilterBar,
                      onSearchTap: _openSearch,
                      onFilterTap: () =>
                          setState(() => _showFilterBar = !_showFilterBar),
                    ),
                    const SizedBox(height: HcSpace.sm),
                    _QuickAccessRow(
                      activeCategory: _activeFilter,
                      onCategoriesTap: _openCategories,
                      onNearbyTap: _openNearbyLocations,
                      onFilterPageTap: _openFilterPage,
                      onClearFilter: _activeFilter == null
                          ? null
                          : () => setState(() => _activeFilter = null),
                    ),
                    AnimatedSwitcher(
                      duration: HcMotion.of(context, HcMotion.fast),
                      child: _showFilterBar
                          ? Padding(
                              key: const ValueKey('filter-bar'),
                              padding: const EdgeInsets.only(top: HcSpace.sm),
                              child: _CategoryFilterStrip(
                                selected: _activeFilter,
                                onSelect: (cat) =>
                                    setState(() => _activeFilter = cat),
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey('no-filter')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPositionedMarker(
    Location location,
    Rect destRect, {
    required int index,
  }) {
    final rel = CairoLocations.mapPositions[location.id] ?? const Offset(0.5, 0.5);
    const markerSize = 64.0;
    final left = destRect.left + rel.dx * destRect.width - markerSize / 2;
    final top = destRect.top + rel.dy * destRect.height - markerSize / 2;

    final matchesFilter =
        _activeFilter == null || location.category == _activeFilter;

    return Positioned(
      left: left,
      top: top,
      child: AnimatedOpacity(
        duration: HcMotion.of(context, HcMotion.fast),
        opacity: matchesFilter ? 1.0 : 0.25,
        child: MapLocationMarker(
          location: location,
          highlighted: _activeFilter != null && matchesFilter,
          staggerIndex: index,
          onTap: () => _openLocation(location),
        ),
      ),
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  const _TopHeaderBar({
    required this.hasActiveFilter,
    required this.showFilterBar,
    required this.onSearchTap,
    required this.onFilterTap,
  });

  final bool hasActiveFilter;
  final bool showFilterBar;
  final VoidCallback onSearchTap;
  final VoidCallback onFilterTap;

  @override
  Widget build(BuildContext context) {
    return HcCard(
      translucent: true,
      padding: const EdgeInsets.symmetric(
        horizontal: HcSpace.md,
        vertical: HcSpace.sm,
      ),
      child: Row(
        children: [
          const PyramidEmblem3D(size: 36, interactive: false),
          const SizedBox(width: HcSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('HISTORIC CAIRO', style: HcText.eyebrow),
                Text(
                  'Hidden Cairo',
                  style: HcText.headline.copyWith(color: HcColors.goldLight),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          _HeaderIconButton(
            tooltip: 'Search landmarks',
            icon: Icons.search_rounded,
            active: false,
            onPressed: onSearchTap,
          ),
          const SizedBox(width: HcSpace.xs),
          _HeaderIconButton(
            tooltip: 'Filter markers',
            icon: Icons.tune_rounded,
            active: hasActiveFilter || showFilterBar,
            onPressed: onFilterTap,
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.active,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? HcColors.gold : HcColors.plumRaised.withValues(alpha: 0.8),
        border: Border.all(
          color: active ? HcColors.goldLight : HcColors.goldHairline,
        ),
      ),
      child: IconButton(
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        padding: EdgeInsets.zero,
        icon: Icon(
          icon,
          size: 20,
          color: active ? HcColors.plumDeep : HcColors.goldLight,
        ),
        onPressed: onPressed,
      ),
    );
  }
}

class _QuickAccessRow extends StatelessWidget {
  const _QuickAccessRow({
    required this.activeCategory,
    required this.onCategoriesTap,
    required this.onNearbyTap,
    required this.onFilterPageTap,
    required this.onClearFilter,
  });

  final LocationCategory? activeCategory;
  final VoidCallback onCategoriesTap;
  final VoidCallback onNearbyTap;
  final VoidCallback onFilterPageTap;
  final VoidCallback? onClearFilter;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: HcSpace.sm,
      runSpacing: HcSpace.xs,
      children: [
        _ActionPill(
          icon: Icons.grid_view_rounded,
          label: 'Explore Categories',
          onTap: onCategoriesTap,
        ),
        _ActionPill(
          icon: Icons.near_me_outlined,
          label: 'Nearby Locations',
          onTap: onNearbyTap,
        ),
        _ActionPill(
          icon: Icons.filter_alt_outlined,
          label: 'Filter',
          onTap: onFilterPageTap,
        ),
        if (activeCategory != null && onClearFilter != null)
          _ActionPill(
            icon: Icons.close_rounded,
            label: activeCategory!.label,
            highlighted: true,
            onTap: onClearFilter!,
          ),
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(HcRadii.button),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: highlighted
              ? HcColors.gold.withValues(alpha: 0.9)
              : HcColors.plum.withValues(alpha: 0.78),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HcRadii.button),
            side: BorderSide(
              color: highlighted ? HcColors.goldLight : HcColors.goldBorder,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(HcRadii.button),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: highlighted ? HcColors.plumDeep : HcColors.goldLight,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: HcText.label.copyWith(
                      color: highlighted ? HcColors.plumDeep : HcColors.ivory,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryFilterStrip extends StatelessWidget {
  const _CategoryFilterStrip({
    required this.selected,
    required this.onSelect,
  });

  final LocationCategory? selected;
  final ValueChanged<LocationCategory?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _FilterPill(
            label: 'All',
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final category in LocationCategory.values)
            Padding(
              padding: const EdgeInsets.only(left: HcSpace.sm),
              child: _FilterPill(
                label: category.label,
                selected: selected == category,
                onTap: () => onSelect(selected == category ? null : category),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: HcColors.gold,
      backgroundColor: HcColors.plum.withValues(alpha: 0.85),
      labelStyle: HcText.caption.copyWith(
        color: selected ? HcColors.plumDeep : HcColors.ivory,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: selected ? HcColors.goldLight : HcColors.goldHairline,
      ),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
    );
  }
}
