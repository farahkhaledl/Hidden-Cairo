import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/models/gamification/xp_progress.dart';
import 'package:hidden_cairo/repositories/sandbox_gamification_store.dart';
import 'package:hidden_cairo/views/gamification/explorer_dashboard_screen.dart';
import 'package:hidden_cairo/views/gamification/xp_level_progress_screen.dart';
import 'package:hidden_cairo/views/gamification/widgets/level_progress_card.dart';
import 'package:hidden_cairo/views/home/testing_home_screen.dart';
import 'package:hidden_cairo/views/profile/profile_screen.dart';

import '../helpers/gamification_widget_harness.dart';
import '../helpers/test_app.dart';

void main() {
  group('ExplorerDashboardScreen', () {
    testWidgets(
      'renders level card, quick links to Member 5 screens, and notification bell',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: true),
        );
        addTearDown(h.dispose);
        await h.gamificationController.load();
        await h.notificationController.load();
        await h.leaderboardController.load();

        await tester.pumpWidget(h.mount(const ExplorerDashboardScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Explorer Dashboard'), findsOneWidget);
        expect(find.textContaining('Level 2'), findsWidgets);
        // The level card opens XP & Level Progress; the stat tiles open
        // Streaks, Badges and the Leaderboard ("Rank").
        expect(find.byType(LevelProgressCard), findsOneWidget);
        expect(find.text('Achievements'), findsOneWidget);
        expect(find.text('Badges'), findsWidgets);
        expect(find.text('Rank'), findsOneWidget);
        expect(find.text('Monthly Challenges'), findsOneWidget);
        expect(find.text('Streak'), findsOneWidget);
        expect(find.byTooltip('Notifications'), findsOneWidget);
      },
    );
  });

  group('XpLevelProgressScreen', () {
    testWidgets(
      'shows current level, title, progress, and recent XP transactions',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: false),
        );
        addTearDown(h.dispose);
        await h.gamificationController.load();
        await h.gamificationController.awardXp(
          amount: 140,
          source: XpSource.questCompletion,
          referenceId: 'xp-screen-1',
          description: 'Solved Al-Azhar Riddle',
        );

        await tester.pumpWidget(h.mount(const XpLevelProgressScreen()));
        await tester.pumpAndSettle();

        expect(find.text('XP & Level Progress'), findsOneWidget);
        expect(find.textContaining('140 XP'), findsWidgets);
        expect(find.textContaining('Novice Wanderer'), findsWidgets);

        await tester.scrollUntilVisible(
          find.text('Solved Al-Azhar Riddle'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Solved Al-Azhar Riddle'), findsOneWidget);
      },
    );
  });

  group('ProfileExtensions integration', () {
    testWidgets(
      'injects Level/XP bar and Gamification stats into Member 1 ProfileScreen',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: true),
        );
        addTearDown(h.dispose);
        await h.profileController.load();
        await h.gamificationController.load();

        await tester.pumpWidget(
          h.mount(const ProfileScreen(), withProfileExtensions: true),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Level 2'), findsWidgets);
        expect(find.text('Total XP'), findsOneWidget);
        expect(find.text('Badges'), findsOneWidget);
        expect(find.text('Streak'), findsOneWidget);
      },
    );
  });

  group('TestingHomeScreen manual testing access', () {
    testWidgets(
      'lists buttons for all 8 Member 5 pages and simulator triggers',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: true),
        );
        addTearDown(h.dispose);
        await h.profileController.load();
        await h.gamificationController.load();
        await h.notificationController.load();

        await tester.pumpWidget(h.mount(const TestingHomeScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Explorer Dashboard'), findsOneWidget);
        expect(find.text('XP & Level Progress'), findsOneWidget);
        expect(find.text('Achievements'), findsOneWidget);
        expect(find.text('Badges'), findsOneWidget);
        expect(find.text('Leaderboard'), findsOneWidget);
        expect(find.text('Monthly Challenges'), findsOneWidget);
        expect(find.text('Streaks'), findsOneWidget);
        expect(find.text('Notifications'), findsOneWidget);

        // Simulator controls present for manual testing
        await tester.scrollUntilVisible(
          find.text('+50 XP Landmark'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('+50 XP Landmark'), findsOneWidget);
        expect(find.text('+150 XP Quest'), findsOneWidget);
      },
    );
  });
}
