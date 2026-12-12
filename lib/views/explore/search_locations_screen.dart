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
import 'filter_locations_screen.dart';

/// Live search and keyword filter across Hidden Cairo's seven landmarks.
class SearchLocationsScreen extends StatefulWidget {
  const SearchLocationsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<SearchLocationsScreen> createState() => _SearchLocationsScreenState();
}

class _SearchLocationsScreenState extends State<SearchLocationsScreen> {
  final TextEditingController _queryController = TextEditingController();
  final Set<LocationCategory> _selectedCategories = <LocationCategory>{};

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _queryController.clear();
    setState(() => _selectedCategories.clear());
  }

  void _clearQueryOnly() {
    _queryController.clear();
    setState(() {});
  }

  void _toggleCategory(LocationCategory category) {
    setState(() {
      if (_selectedCategories.contains(category)) {
        _selectedCategories.remove(category);
      } else {
        _selectedCategories.add(category);
      }
    });
  }

  Future<void> _openFilterPage() async {
    final updated = await Navigator.of(context).push<Set<LocationCategory>>(
      HcPageRoute<Set<LocationCategory>>(
        builder:
            (_) => FilterLocationsScreen(
              initialCategories: _selectedCategories,
              returnOnApply: true,
            ),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _selectedCategories
          ..clear()
          ..addAll(updated);
      });
    }
  }

  List<Location> get _filteredLocations {
    final query = _queryController.text.trim().toLowerCase();
    return CairoLocations.all.where((location) {
      if (_selectedCategories.isNotEmpty &&
          !_selectedCategories.contains(location.category)) {
        return false;
      }
      if (query.isEmpty) return true;
      final inFacts = location.historicalFacts.any(
        (fact) => fact.toLowerCase().contains(query),
      );
      return location.name.toLowerCase().contains(query) ||
          location.category.label.toLowerCase().contains(query) ||
          location.description.toLowerCase().contains(query) ||
          location.address.toLowerCase().contains(query) ||
          inFacts;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final query = _queryController.text.trim();
    final hasQuery = _queryController.text.isNotEmpty;
    final results = _filteredLocations;

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: const Text('Search Landmarks'),
      ),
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
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _queryController,
                            onChanged: (_) => setState(() {}),
                            textInputAction: TextInputAction.search,
                            style: HcText.bodyStrong.copyWith(fontSize: 15.5),
                            decoration: InputDecoration(
                              labelText: 'Search Cairo landmarks',
                              hintText: 'Name, category, or keyword…',
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: HcColors.gold,
                              ),
                              suffixIcon:
                                  hasQuery
                                      ? IconButton(
                                        tooltip: 'Clear search',
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 20,
                                          color: HcColors.sand,
                                        ),
                                        onPressed: _clearQueryOnly,
                                      )
                                      : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: HcSpace.sm),
                        Container(
                          height: 54,
                          width: 54,
                          decoration: BoxDecoration(
                            color:
                                _selectedCategories.isNotEmpty
                                    ? HcColors.gold
                                    : HcColors.plumRaised,
                            borderRadius: BorderRadius.circular(HcRadii.field),
                            border: Border.all(
                              color:
                                  _selectedCategories.isNotEmpty
                                      ? HcColors.goldLight
                                      : HcColors.goldHairline,
                            ),
                          ),
                          child: IconButton(
                            tooltip: 'Filter locations',
                            icon: Icon(
                              Icons.tune_rounded,
                              color:
                                  _selectedCategories.isNotEmpty
                                      ? HcColors.plumDeep
                                      : HcColors.goldLight,
                            ),
                            onPressed: _openFilterPage,
                          ),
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
                        _FilterChip(
                          label: 'All',
                          selected: _selectedCategories.isEmpty,
                          onTap:
                              () => setState(() => _selectedCategories.clear()),
                        ),
                        for (final category in LocationCategory.values)
                          Padding(
                            padding: const EdgeInsets.only(left: HcSpace.sm),
                            child: _FilterChip(
                              label: category.label,
                              selected: _selectedCategories.contains(category),
                              onTap: () => _toggleCategory(category),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      HcSpace.lg,
                      HcSpace.md,
                      HcSpace.lg,
                      HcSpace.xs,
                    ),
                    child: Row(
                      children: [
                        Text(
                          results.length == 1
                              ? '1 LANDMARK'
                              : '${results.length} LANDMARKS',
                          style: HcText.eyebrow,
                        ),
                        if (query.isNotEmpty) ...[
                          const SizedBox(width: HcSpace.sm),
                          Expanded(
                            child: Text(
                              'matching "$query"',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: HcText.caption,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child:
                        results.isEmpty
                            ? _EmptySearchState(
                              query: query,
                              onClear: _clearSearch,
                            )
                            : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                HcSpace.lg,
                                HcSpace.sm,
                                HcSpace.lg,
                                HcSpace.xxl,
                              ),
                              itemCount: results.length,
                              itemBuilder: (context, index) {
                                final location = results[index];
                                return HcEntrance(
                                  key: ValueKey(location.id),
                                  index: index,
                                  child: _SearchResultCard(
                                    location: location,
                                    onTap:
                                        () => Navigator.of(context).pushNamed(
                                          AppRoutes.locationDetails,
                                          arguments: location,
                                        ),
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

class _SearchResultCard extends StatelessWidget {
  const _SearchResultCard({required this.location, required this.onTap});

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(HcRadii.field),
                    child: SizedBox(
                      width: 76,
                      height: 88,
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
                            fontSize: 19,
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
                        const SizedBox(height: HcSpace.xs),
                        Text(
                          location.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: HcText.body.copyWith(fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: HcSpace.xs),
                  const Padding(
                    padding: EdgeInsets.only(top: HcSpace.lg),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: HcColors.gold,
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

class _EmptySearchState extends StatelessWidget {
  const _EmptySearchState({required this.query, required this.onClear});

  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(HcSpace.lg),
        child: HcCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: HcColors.plumRaised,
                  border: Border.all(color: HcColors.goldBorder),
                ),
                child: const Icon(
                  Icons.search_off_rounded,
                  color: HcColors.gold,
                  size: 28,
                ),
              ),
              const SizedBox(height: HcSpace.md),
              Text(
                'No matching landmarks',
                style: HcText.headline,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: HcSpace.xs),
              Text(
                query.isEmpty
                    ? 'No landmarks match the selected category.'
                    : 'Nothing matched "$query". Try a landmark name, category, or historical keyword such as Mamluk, Fatimid, or citadel.',
                style: HcText.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: HcSpace.lg),
              HcButton(
                label: 'Clear Search',
                variant: HcButtonVariant.outline,
                expand: false,
                onPressed: onClear,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
