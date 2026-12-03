import 'package:flutter/material.dart';

import '../../controllers/gamification_scope.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_typography.dart';
import '../gamification/explorer_dashboard_screen.dart';
import '../profile/profile_screen.dart';
import 'explore_map_screen.dart';

/// Signed-in application shell whose primary Home tab is [ExploreMapScreen],
/// with Member 5's [ExplorerDashboardScreen] and Member 1's [ProfileScreen].
class ExploreShell extends StatefulWidget {
  const ExploreShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<ExploreShell> createState() => _ExploreShellState();
}

class _ExploreShellState extends State<ExploreShell> {
  late int _index = widget.initialIndex.clamp(0, 2);

  void _selectTab(int index) {
    if (_index != index) setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final hasGamification = GamificationScope.maybeOf(context) != null;

    return Scaffold(
      backgroundColor: HcColors.night,
      body: IndexedStack(
        index: _index,
        children: [
          const ExploreMapScreen(),
          if (hasGamification)
            const ExplorerDashboardScreen()
          else
            const SizedBox.shrink(),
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
              icon: Icon(Icons.emoji_events_outlined, color: HcColors.sandMuted),
              selectedIcon:
                  Icon(Icons.emoji_events_rounded, color: HcColors.goldLight),
              label: 'Dashboard',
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
