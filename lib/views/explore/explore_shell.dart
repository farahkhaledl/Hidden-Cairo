import 'package:flutter/material.dart';

import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_typography.dart';
import '../profile/profile_screen.dart';
import 'categories_screen.dart';
import 'explore_map_screen.dart';
import 'search_locations_screen.dart';

/// Signed-in application shell whose primary Home tab is [ExploreMapScreen].
class ExploreShell extends StatefulWidget {
  const ExploreShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<ExploreShell> createState() => _ExploreShellState();
}

class _ExploreShellState extends State<ExploreShell> {
  late int _index = widget.initialIndex;

  void _selectTab(int index) {
    if (_index != index) setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HcColors.night,
      body: IndexedStack(
        index: _index,
        children: [
          ExploreMapScreen(
            onOpenCategories: () => _selectTab(1),
            onOpenSearch: () => _selectTab(2),
          ),
          const CategoriesScreen(embedded: true),
          const SearchLocationsScreen(embedded: true),
          const ProfileScreen(embedded: true),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: HcColors.plumDeep,
          border: Border(
            top: BorderSide(color: HcColors.goldHairline, width: 0.8),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _selectTab,
          backgroundColor: HcColors.plumDeep,
          surfaceTintColor: Colors.transparent,
          indicatorColor: HcColors.gold.withValues(alpha: 0.18),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => HcText.caption.copyWith(
              color: states.contains(WidgetState.selected)
                  ? HcColors.goldLight
                  : HcColors.sandMuted,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
            ),
          ),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.explore_outlined, color: HcColors.sandMuted),
              selectedIcon: Icon(Icons.explore_rounded, color: HcColors.goldLight),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined, color: HcColors.sandMuted),
              selectedIcon: Icon(Icons.grid_view_rounded, color: HcColors.goldLight),
              label: 'Categories',
            ),
            NavigationDestination(
              icon: Icon(Icons.search_rounded, color: HcColors.sandMuted),
              selectedIcon: Icon(Icons.search_rounded, color: HcColors.goldLight),
              label: 'Search',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded, color: HcColors.sandMuted),
              selectedIcon: Icon(Icons.person_rounded, color: HcColors.goldLight),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
