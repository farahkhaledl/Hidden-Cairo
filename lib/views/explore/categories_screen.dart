import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/cairo_locations.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/location.dart';
import '../profile/widgets/profile_backdrop.dart';

class _CategoryMeta {
  const _CategoryMeta({
    required this.description,
    required this.icon,
    required this.focalAlignment,
    required this.tint,
  });

  final String description;
  final IconData icon;
  final Alignment focalAlignment;
  final Color tint;
}

const Map<LocationCategory, _CategoryMeta> _categoryMeta = {
  LocationCategory.historical: _CategoryMeta(
    description:
        'Fortresses, medieval gates, and seats of Cairo\'s ruling dynasties.',
    icon: Icons.account_balance_rounded,
    focalAlignment: Alignment(0.45, -0.45),
    tint: Color(0x66351C28),
  ),
  LocationCategory.cultural: _CategoryMeta(
    description:
        'Living heritage streets, historic bazaars, and centuries-old quarters.',
    icon: Icons.storefront_rounded,
    focalAlignment: Alignment(-0.2, -0.2),
    tint: Color(0x66402330),
  ),
  LocationCategory.religious: _CategoryMeta(
    description:
        'Revered mosques and centers of Islamic learning across Historic Cairo.',
    icon: Icons.mosque_rounded,
    focalAlignment: Alignment(0.2, -0.7),
    tint: Color(0x662A1B2E),
  ),
  LocationCategory.architectural: _CategoryMeta(
    description:
        'Monumental stone portals, soaring minarets, and Mamluk masterworks.',
    icon: Icons.architecture_rounded,
    focalAlignment: Alignment(-0.2, 0.15),
    tint: Color(0x663A2229),
  ),
  LocationCategory.hiddenGems: _CategoryMeta(
    description:
        'Serene, tucked-away sanctuaries prized for rare details and quiet beauty.',
    icon: Icons.auto_awesome_rounded,
    focalAlignment: Alignment(0.55, 0.35),
    tint: Color(0x662B192B),
  ),
};

/// Interactive Explore Categories page displaying the five landmark categories
/// and filtering to location cards when a category is selected.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  LocationCategory? _selectedCategory;

  void _selectCategory(LocationCategory category) {
    HapticFeedback.selectionClick();
    setState(() => _selectedCategory = category);
  }

  void _clearSelection() {
    HapticFeedback.selectionClick();
    setState(() => _selectedCategory = null);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedCategory;

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded && selected == null,
        leading:
            selected != null
                ? IconButton(
                  tooltip: 'All Categories',
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: HcColors.ivory,
                    size: 20,
                  ),
                  onPressed: _clearSelection,
                )
                : null,
        title: Text(selected?.label ?? 'Explore Categories'),
      ),
      body: ProfileBackdrop(
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: HcMotion.of(context, HcMotion.medium),
            switchInCurve: HcMotion.enter,
            switchOutCurve: HcMotion.exit,
            child:
                selected == null
                    ? _CategoryGridView(
                      key: const ValueKey('all-categories'),
                      onSelect: _selectCategory,
                    )
                    : _CategoryLocationsView(
                      key: ValueKey(selected),
                      category: selected,
                      locations: CairoLocations.byCategory(selected),
                      onBackToCategories: _clearSelection,
                    ),
          ),
        ),
      ),
    );
  }
}

class _CategoryGridView extends StatelessWidget {
  const _CategoryGridView({super.key, required this.onSelect});

  final ValueChanged<LocationCategory> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HcSpace.lg,
        HcSpace.md,
        HcSpace.lg,
        HcSpace.xxl,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HcEntrance(
                  index: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CURATED COLLECTION', style: HcText.eyebrow),
                      const SizedBox(height: HcSpace.xs),
                      Text(
                        'Choose a lens to explore Cairo\'s landmarks.',
                        style: HcText.body,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: HcSpace.lg),
                for (var i = 0; i < LocationCategory.values.length; i++)
                  HcEntrance(
                    index: i + 1,
                    child: _CategoryCard(
                      category: LocationCategory.values[i],
                      meta: _categoryMeta[LocationCategory.values[i]]!,
                      count:
                          CairoLocations.byCategory(
                            LocationCategory.values[i],
                          ).length,
                      onTap: () => onSelect(LocationCategory.values[i]),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryCard extends StatefulWidget {
  const _CategoryCard({
    required this.category,
    required this.meta,
    required this.count,
    required this.onTap,
  });

  final LocationCategory category;
  final _CategoryMeta meta;
  final int count;
  final VoidCallback onTap;

  @override
  State<_CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<_CategoryCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduced = HcMotion.reduced(context);
    final countLabel =
        widget.count == 1 ? '1 location' : '${widget.count} locations';

    return Padding(
      padding: const EdgeInsets.only(bottom: HcSpace.md),
      child: Semantics(
        button: true,
        label: '${widget.category.label}, $countLabel',
        child: GestureDetector(
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed && !reduced ? 0.98 : 1.0,
            duration: HcMotion.fast,
            curve: HcMotion.enter,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(HcRadii.card),
              child: Container(
                decoration: BoxDecoration(
                  color: HcColors.plum,
                  borderRadius: BorderRadius.circular(HcRadii.card),
                  border: Border.all(color: HcColors.goldHairline),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 112,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            CairoLocations.mapImageAsset,
                            fit: BoxFit.cover,
                            alignment: widget.meta.focalAlignment,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  widget.meta.tint,
                                  HcColors.plum.withValues(alpha: 0.92),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: HcSpace.md,
                            left: HcSpace.md,
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: HcColors.plumDeep.withValues(
                                  alpha: 0.85,
                                ),
                                border: Border.all(color: HcColors.goldBorder),
                              ),
                              child: Icon(
                                widget.meta.icon,
                                color: HcColors.goldLight,
                                size: 20,
                              ),
                            ),
                          ),
                          Positioned(
                            top: HcSpace.md,
                            right: HcSpace.md,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: HcColors.plumDeep.withValues(
                                  alpha: 0.85,
                                ),
                                borderRadius: BorderRadius.circular(
                                  HcRadii.button,
                                ),
                                border: Border.all(
                                  color: HcColors.goldHairline,
                                ),
                              ),
                              child: Text(
                                countLabel.toUpperCase(),
                                style: HcText.eyebrow.copyWith(fontSize: 10.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        HcSpace.lg,
                        HcSpace.sm,
                        HcSpace.lg,
                        HcSpace.lg,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.category.label,
                                  style: HcText.headline.copyWith(
                                    color: HcColors.goldLight,
                                  ),
                                ),
                                const SizedBox(height: HcSpace.xs),
                                Text(
                                  widget.meta.description,
                                  style: HcText.body,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: HcSpace.sm),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: HcColors.gold,
                          ),
                        ],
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

class _CategoryLocationsView extends StatelessWidget {
  const _CategoryLocationsView({
    super.key,
    required this.category,
    required this.locations,
    required this.onBackToCategories,
  });

  final LocationCategory category;
  final List<Location> locations;
  final VoidCallback onBackToCategories;

  @override
  Widget build(BuildContext context) {
    final meta = _categoryMeta[category]!;
    final countLabel =
        locations.length == 1 ? '1 location' : '${locations.length} locations';

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HcSpace.lg,
        HcSpace.md,
        HcSpace.lg,
        HcSpace.xxl,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HcEntrance(
                  index: 0,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              countLabel.toUpperCase(),
                              style: HcText.eyebrow,
                            ),
                            const SizedBox(height: HcSpace.xs),
                            Text(meta.description, style: HcText.body),
                          ],
                        ),
                      ),
                      const SizedBox(width: HcSpace.sm),
                      OutlinedButton.icon(
                        onPressed: onBackToCategories,
                        icon: const Icon(Icons.grid_view_rounded, size: 16),
                        label: const Text('All'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: HcSpace.lg),
                for (var i = 0; i < locations.length; i++)
                  HcEntrance(
                    index: i + 1,
                    child: _LocationCard(
                      location: locations[i],
                      icon: meta.icon,
                      onTap:
                          () => Navigator.of(context).pushNamed(
                            AppRoutes.locationDetails,
                            arguments: locations[i],
                          ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.location,
    required this.icon,
    required this.onTap,
  });

  final Location location;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
              padding: const EdgeInsets.all(HcSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(HcRadii.field),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: Image.asset(
                            location.image,
                            fit: BoxFit.cover,
                            errorBuilder:
                                (_, __, ___) => Container(
                                  decoration: BoxDecoration(
                                    color: HcColors.plumRaised,
                                    border: Border.all(
                                      color: HcColors.goldBorder,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      HcRadii.field,
                                    ),
                                  ),
                                  child: Icon(
                                    icon,
                                    color: HcColors.goldLight,
                                    size: 20,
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
                            Text(
                              location.name,
                              style: HcText.headline.copyWith(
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
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: HcColors.gold,
                      ),
                    ],
                  ),
                  const SizedBox(height: HcSpace.md),
                  Text(
                    location.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: HcText.body,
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
