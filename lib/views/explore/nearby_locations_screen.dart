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

/// Curated collection of Hidden Cairo's seven historical landmarks with
/// category filtering and direct access to Location Details.
class NearbyLocationsScreen extends StatefulWidget {
  const NearbyLocationsScreen({super.key});

  @override
  State<NearbyLocationsScreen> createState() => _NearbyLocationsScreenState();
}

class _NearbyLocationsScreenState extends State<NearbyLocationsScreen> {
  LocationCategory? _selectedCategory;

  List<Location> get _locations =>
      _selectedCategory == null
          ? CairoLocations.all
          : CairoLocations.byCategory(_selectedCategory!);

  void _openDetails(Location location) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.locationDetails, arguments: location);
  }

  @override
  Widget build(BuildContext context) {
    final locations = _locations;

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Nearby Locations')),
      body: ProfileBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      HcSpace.lg,
                      HcSpace.md,
                      HcSpace.lg,
                      HcSpace.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('HISTORIC CAIRO', style: HcText.eyebrow),
                        const SizedBox(height: HcSpace.xs),
                        Text(
                          'Curated landmarks across Old Cairo.',
                          style: HcText.body,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: HcSpace.lg,
                      ),
                      children: [
                        _CategoryChip(
                          label: 'All',
                          selected: _selectedCategory == null,
                          onTap: () => setState(() => _selectedCategory = null),
                        ),
                        for (final category in LocationCategory.values)
                          Padding(
                            padding: const EdgeInsets.only(left: HcSpace.sm),
                            child: _CategoryChip(
                              label: category.label,
                              selected: _selectedCategory == category,
                              onTap:
                                  () => setState(
                                    () =>
                                        _selectedCategory =
                                            _selectedCategory == category
                                                ? null
                                                : category,
                                  ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: HcSpace.sm),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        HcSpace.lg,
                        HcSpace.sm,
                        HcSpace.lg,
                        HcSpace.xxl,
                      ),
                      itemCount: locations.length,
                      itemBuilder: (context, index) {
                        final location = locations[index];
                        return HcEntrance(
                          key: ValueKey(location.id),
                          index: index,
                          child: _NearbyLocationCard(
                            location: location,
                            onViewDetails: () => _openDetails(location),
                          ),
                        );
                      },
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

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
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
      backgroundColor: HcColors.plumRaised,
      labelStyle: HcText.label.copyWith(
        color: selected ? HcColors.plumDeep : HcColors.sand,
      ),
      side: BorderSide(
        color: selected ? HcColors.goldLight : HcColors.goldHairline,
      ),
      showCheckmark: false,
    );
  }
}

class _NearbyLocationCard extends StatelessWidget {
  const _NearbyLocationCard({
    required this.location,
    required this.onViewDetails,
  });

  final Location location;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    final mapRel =
        CairoLocations.mapPositions[location.id] ?? const Offset(0.5, 0.5);

    return Padding(
      padding: const EdgeInsets.only(bottom: HcSpace.md),
      child: HcCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(HcRadii.card),
              ),
              child: SizedBox(
                height: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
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
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            HcColors.plum.withValues(alpha: 0.9),
                          ],
                          stops: const [0.35, 1.0],
                        ),
                      ),
                    ),
                    Positioned(
                      top: HcSpace.md,
                      left: HcSpace.md,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: HcColors.plumDeep.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(HcRadii.button),
                          border: Border.all(color: HcColors.goldBorder),
                        ),
                        child: Text(
                          location.category.label.toUpperCase(),
                          style: HcText.eyebrow.copyWith(fontSize: 10.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                HcSpace.lg,
                HcSpace.sm,
                HcSpace.lg,
                HcSpace.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    location.name,
                    style: HcText.headline.copyWith(color: HcColors.ivory),
                  ),
                  const SizedBox(height: HcSpace.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.place_outlined,
                          size: 16,
                          color: HcColors.gold,
                        ),
                      ),
                      const SizedBox(width: HcSpace.xs),
                      Expanded(
                        child: Text(
                          location.address,
                          style: HcText.caption.copyWith(color: HcColors.sand),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: HcSpace.sm),
                  Text(
                    location.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: HcText.body,
                  ),
                  const SizedBox(height: HcSpace.md),
                  HcButton(
                    label: 'View Details',
                    trailingArrow: true,
                    onPressed: onViewDetails,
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
