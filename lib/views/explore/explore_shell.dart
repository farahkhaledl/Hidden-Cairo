import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/collection_scope.dart';
import '../../controllers/gamification_scope.dart';
import '../../controllers/quest_scope.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_typography.dart';
import '../collection/my_cairo_collection_screen.dart';
import '../gamification/explorer_dashboard_screen.dart';
import '../profile/profile_screen.dart';
import '../quests/quest_list_screen.dart';
import 'explore_map_screen.dart';

/// Signed-in application shell whose primary Home tab is [ExploreMapScreen],
/// with Member 3's [QuestListScreen] (when the quest module is mounted),
/// Member 4's [MyCairoCollectionScreen] (when the collection module is
/// mounted), Member 5's [ExplorerDashboardScreen] and Member 1's [ProfileScreen].
class ExploreShell extends StatefulWidget {
  const ExploreShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<ExploreShell> createState() => _ExploreShellState();
}

class _ExploreShellState extends State<ExploreShell>
    with SingleTickerProviderStateMixin {
  late int _index = widget.initialIndex.clamp(0, 4);
  int _direction = 1;

  late final AnimationController _tabAnim = AnimationController(
    vsync: this,
    duration: HcMotion.fast,
    value: 1.0,
  );

  void _selectTab(int next) {
    if (_index == next) return;
    HapticFeedback.selectionClick();
    setState(() {
      _direction = next > _index ? 1 : -1;
      _index = next;
    });
    if (HcMotion.reduced(context)) {
      _tabAnim.value = 1.0;
    } else {
      _tabAnim.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _tabAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gamScope = GamificationScope.maybeOf(
      context,
      aspect: GamificationAspect.gamification,
    );
    final unread = context.unreadNotificationCount;
    final attentionCount =
        unread + (gamScope?.gamification.claimableChallengesCount ?? 0);

    final curved = CurvedAnimation(parent: _tabAnim, curve: HcMotion.enter);

    // Member 3's Quests tab appears only when QuestScope is mounted.
    final hasQuests = QuestScope.isMounted(context);
    // Member 4's Collection tab appears only when CollectionScope is mounted.
    final hasCollection = CollectionScope.isMounted(context);
    final tabCount = 3 + (hasQuests ? 1 : 0) + (hasCollection ? 1 : 0);
    if (_index >= tabCount) _index = tabCount - 1;
    var t = 0;
    final exploreTab = t++;
    final questsTab = hasQuests ? t++ : -1;
    final collectionTab = hasCollection ? t++ : -1;
    final dashboardTab = t++;
    final profileTab = t++;

    return Scaffold(
      backgroundColor: HcColors.night,
      body: FadeTransition(
        opacity: Tween<double>(begin: 0.72, end: 1.0).animate(curved),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset(0.025 * _direction, 0),
            end: Offset.zero,
          ).animate(curved),
          child: IndexedStack(
            index: _index,
            children: [
              TickerMode(
                enabled: _index == exploreTab,
                child: const ExploreMapScreen(),
              ),
              if (hasQuests)
                TickerMode(
                  enabled: _index == questsTab,
                  child: const QuestListScreen(embedded: true),
                ),
              if (hasCollection)
                TickerMode(
                  enabled: _index == collectionTab,
                  child: const MyCairoCollectionScreen(embedded: true),
                ),
              TickerMode(
                enabled: _index == dashboardTab,
                child:
                    gamScope != null
                        ? const ExplorerDashboardScreen()
                        : const SizedBox.shrink(),
              ),
              TickerMode(
                enabled: _index == profileTab,
                child: const ProfileScreen(embedded: true),
              ),
            ],
          ),
        ),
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
          animationDuration: HcMotion.medium,
          indicatorColor: HcColors.gold.withValues(alpha: 0.18),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => HcText.caption.copyWith(
              color:
                  states.contains(WidgetState.selected)
                      ? HcColors.goldLight
                      : HcColors.sandMuted,
              fontWeight:
                  states.contains(WidgetState.selected)
                      ? FontWeight.w700
                      : FontWeight.w500,
            ),
          ),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.explore_outlined, color: HcColors.sandMuted),
              selectedIcon: Icon(
                Icons.explore_rounded,
                color: HcColors.goldLight,
              ),
              label: 'Explore',
            ),
            if (hasQuests)
              const NavigationDestination(
                icon: Icon(Icons.map_outlined, color: HcColors.sandMuted),
                selectedIcon: Icon(
                  Icons.map_rounded,
                  color: HcColors.goldLight,
                ),
                label: 'Quests',
              ),
            if (hasCollection)
              const NavigationDestination(
                icon: Icon(
                  Icons.collections_bookmark_outlined,
                  color: HcColors.sandMuted,
                ),
                selectedIcon: Icon(
                  Icons.collections_bookmark_rounded,
                  color: HcColors.goldLight,
                ),
                label: 'Collection',
              ),
            NavigationDestination(
              icon: _NavIconWithDot(
                icon: Icons.emoji_events_outlined,
                color: HcColors.sandMuted,
                showDot: attentionCount > 0,
              ),
              selectedIcon: _NavIconWithDot(
                icon: Icons.emoji_events_rounded,
                color: HcColors.goldLight,
                showDot: attentionCount > 0,
              ),
              label: 'Dashboard',
            ),
            const NavigationDestination(
              icon: Icon(
                Icons.person_outline_rounded,
                color: HcColors.sandMuted,
              ),
              selectedIcon: Icon(
                Icons.person_rounded,
                color: HcColors.goldLight,
              ),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _NavIconWithDot extends StatelessWidget {
  const _NavIconWithDot({
    required this.icon,
    required this.color,
    required this.showDot,
  });

  final IconData icon;
  final Color color;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, color: color),
        if (showDot)
          Positioned(
            right: -3,
            top: -2,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: HcColors.gold,
                border: Border.all(color: HcColors.plumDeep, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }
}
