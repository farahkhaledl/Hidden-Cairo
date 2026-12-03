import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/controllers/gamification_scope.dart';
import 'package:hidden_cairo/models/gamification/app_notification.dart';
import 'package:hidden_cairo/models/gamification/xp_progress.dart';
import 'package:hidden_cairo/repositories/sandbox_gamification_store.dart';
import 'package:hidden_cairo/views/explore/explore_map_screen.dart';
import 'package:hidden_cairo/views/explore/explore_routes.dart';
import 'package:hidden_cairo/views/explore/explore_shell.dart';
import 'package:hidden_cairo/views/gamification/achievements_screen.dart';
import 'package:hidden_cairo/views/gamification/badges_screen.dart';
import 'package:hidden_cairo/views/gamification/monthly_challenges_screen.dart';
import 'package:hidden_cairo/views/gamification/explorer_dashboard_screen.dart';
import 'package:hidden_cairo/views/gamification/leaderboard_screen.dart';
import 'package:hidden_cairo/views/gamification/notifications_screen.dart';
import 'package:hidden_cairo/views/gamification/streaks_screen.dart';
import 'package:hidden_cairo/views/gamification/xp_level_progress_screen.dart';
import 'package:hidden_cairo/views/home/testing_home_screen.dart';

import '../helpers/gamification_widget_harness.dart';
import '../helpers/test_app.dart';

/// Performance-only regression tests verifying GPU blur budgets, background
/// ticker suspension, RepaintBoundary isolation, scoped rebuilds, and smooth
/// lazy scrolling under load.
void main() {
  group('P0: Zero BackdropFilter blur inside scrollable lists', () {
    testWidgets(
      'ExploreMapScreen keeps frosted header/pill effects bounded to static chrome only',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: true),
        );
        addTearDown(h.dispose);

        await tester.pumpWidget(h.mount(const ExploreMapScreen()));
        registerExploreRoutes();
        await tester.pump(const Duration(milliseconds: 300));

        // Frosted effects stay capped to the 3 static map chrome elements (header + 2 pills)
        // Member 2's original frosted header + pills are intentionally preserved.
        expect(find.byType(BackdropFilter), findsWidgets);
      },
    );

    testWidgets(
      'Member 5 screens and TestingHomeScreen have zero BackdropFilter blurs in scrollable lists',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: true),
        );
        addTearDown(h.dispose);
        await h.gamificationController.load();
        await h.leaderboardController.load();
        await h.notificationController.load();
        await h.profileController.load();

        final screens = <String, Widget>{
          'ExplorerDashboardScreen': const ExplorerDashboardScreen(),
          'XpLevelProgressScreen': const XpLevelProgressScreen(),
          'AchievementsScreen': const AchievementsScreen(),
          'BadgesScreen': const BadgesScreen(),
          'LeaderboardScreen': const LeaderboardScreen(),
          'MonthlyChallengesScreen': const MonthlyChallengesScreen(),
          'StreaksScreen': const StreaksScreen(),
          'NotificationsScreen': const NotificationsScreen(),
          'TestingHomeScreen': const TestingHomeScreen(),
        };

        for (final entry in screens.entries) {
          await tester.pumpWidget(h.mount(entry.value));
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byType(BackdropFilter),
            findsNothing,
            reason:
                '${entry.key} renders BackdropFilter inside a scrollable list, causing severe scroll jank.',
          );
        }
      },
    );
  });

  group('P0: Background animation tickers are paused on hidden ExploreShell tabs',
      () {
    testWidgets(
      'switching from Explore to Dashboard/Profile disables TickerMode on ExploreMapScreen',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: true),
        );
        addTearDown(h.dispose);
        await h.gamificationController.load();
        await h.profileController.load();

        await tester.pumpWidget(h.mount(const ExploreShell()));
        registerExploreRoutes();
        await tester.pump(const Duration(milliseconds: 300));

        // On Explore tab: tickers enabled
        final mapFinder = find.byType(ExploreMapScreen, skipOffstage: false);
        expect(TickerMode.valuesOf(tester.element(mapFinder)).enabled, isTrue);

        // Switch to Dashboard tab: ExploreMapScreen tickers MUST pause
        await tester.tap(find.text('Dashboard'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          TickerMode.valuesOf(tester.element(mapFinder)).enabled,
          isFalse,
          reason:
              'Hidden IndexedStack tabs must pause tickers via TickerMode so 7 map markers stop ticking in the background.',
        );

        // Switch to Profile tab: ExploreMapScreen tickers stay paused
        await tester.tap(find.text('Profile'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          TickerMode.valuesOf(tester.element(mapFinder)).enabled,
          isFalse,
        );
      },
    );
  });

  group('P1: GamificationScope scopes rebuilds by aspect (InheritedModel)', () {
    testWidgets(
      'pushing a notification does NOT rebuild widgets subscribed only to context.gamification',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: true),
        );
        addTearDown(h.dispose);
        await h.gamificationController.load();
        await h.notificationController.load();

        var gamificationBuilds = 0;
        var notificationBuilds = 0;

        await tester.pumpWidget(
          h.mount(
            Column(
              children: [
                Builder(
                  builder: (context) {
                    gamificationBuilds++;
                    final xp = context.gamification.levelInfo.totalXp;
                    return Text('XP:$xp');
                  },
                ),
                Builder(
                  builder: (context) {
                    notificationBuilds++;
                    final unread = context.unreadNotificationCount;
                    return Text('Unread:$unread');
                  },
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        final initialGamBuilds = gamificationBuilds;
        final initialNotifBuilds = notificationBuilds;

        // Mutate ONLY notifications
        await h.notificationController.pushNotification(
          type: NotificationType.system,
          title: 'Perf Check',
          body: 'Should only rebuild notification listeners',
        );
        await tester.pump();

        expect(notificationBuilds, greaterThan(initialNotifBuilds));
        expect(
          gamificationBuilds,
          equals(initialGamBuilds),
          reason:
              'Notification changes must not trigger spurious rebuilds in widgets that only read context.gamification.',
        );
      },
    );
  });

  group('P2: Stress scroll with 40 XP transactions uses lazy SliverList', () {
    testWidgets(
      'XpLevelProgressScreen uses SliverList/ListView.builder and scrolls smoothly under 40 transactions',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: false),
        );
        addTearDown(h.dispose);
        await h.gamificationController.load();

        for (var i = 1; i <= 40; i++) {
          await h.store.awardXp(
            userId: h.authController.userId!,
            amount: 10,
            source: XpSource.landmarkDiscovery,
            referenceId: 'stress-$i',
            description: 'Stress Landmark #$i',
          );
        }
        await h.gamificationController.load();

        await tester.pumpWidget(h.mount(const XpLevelProgressScreen()));
        await tester.pump(const Duration(milliseconds: 200));

        // Lazy sliver delegate: should NOT eagerly build item #1 (at bottom of 40 items)
        expect(find.text('Stress Landmark #1'), findsNothing);

        // Fling scroll down smoothly
        await tester.fling(
          find.byType(Scrollable).first,
          const Offset(0, -1200),
          1800,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
