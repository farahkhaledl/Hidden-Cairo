import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/models/gamification/gamification_event.dart';
import 'package:hidden_cairo/models/gamification/leaderboard_entry.dart';
import 'package:hidden_cairo/repositories/sandbox_gamification_store.dart';
import 'package:hidden_cairo/views/gamification/monthly_challenges_screen.dart';
import 'package:hidden_cairo/views/gamification/leaderboard_screen.dart';
import 'package:hidden_cairo/views/gamification/notifications_screen.dart';
import 'package:hidden_cairo/views/gamification/streaks_screen.dart';

import '../helpers/gamification_widget_harness.dart';
import '../helpers/test_app.dart';

void main() {
  group('LeaderboardScreen', () {
    testWidgets(
      'renders podium, rankings, current user bar, and switches period',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: true),
        );
        addTearDown(h.dispose);
        await h.leaderboardController.load();

        await tester.pumpWidget(h.mount(const LeaderboardScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Leaderboard'), findsOneWidget);
        expect(find.text('@cairo_chronicler'), findsWidgets);
        expect(find.text('This Week'), findsOneWidget);

        await tester.tap(find.text('This Week'));
        await tester.pumpAndSettle();
        expect(h.leaderboardController.period, LeaderboardPeriod.weekly);
      },
    );
  });

  group('MonthlyChallengesScreen', () {
    testWidgets(
      'displays challenges and claims XP reward for completed challenge',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: false),
        );
        addTearDown(h.dispose);
        await h.gamificationController.load();
        // "Whispers of the Minarets" is a monthly challenge: 3 quests.
        for (var i = 1; i <= 3; i++) {
          await h.gamificationController.trackEvent(
            GamificationEvent.questCompleted(
              questId: 'dc-q$i',
              questTitle: 'Citadel Quest $i',
            ),
          );
        }

        await tester.pumpWidget(h.mount(const MonthlyChallengesScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Monthly Challenges'), findsOneWidget);
        expect(find.text('Whispers of the Minarets'), findsOneWidget);
        expect(find.text('Claim +180 XP'), findsOneWidget);

        final xpBefore = h.gamificationController.summary!.totalXp;
        await tester.tap(find.text('Claim +180 XP'));
        await tester.pumpAndSettle();

        expect(h.gamificationController.summary!.totalXp, xpBefore + 180);
        expect(find.text('Claimed'), findsOneWidget);
      },
    );
  });

  group('StreaksScreen', () {
    testWidgets('displays current/longest streak and records daily check-in', (
      tester,
    ) async {
      usePhoneSize(tester);
      final h = GamificationWidgetHarness(
        store: SandboxGamificationStore(seedDemoUser: true),
      );
      addTearDown(h.dispose);
      await h.gamificationController.load();

      await tester.pumpWidget(h.mount(const StreaksScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Streaks'), findsOneWidget);
      expect(find.text('Check In Today'), findsOneWidget);

      await tester.tap(find.text('Check In Today'));
      await tester.pumpAndSettle();

      expect(h.gamificationController.streakInfo.checkedInToday, isTrue);
      expect(h.gamificationController.streakInfo.currentStreak, 3);
      expect(find.text('Checked In Today'), findsOneWidget);
    });
  });

  group('NotificationsScreen', () {
    testWidgets(
      'shows unread notifications and clears unread count on Mark all read',
      (tester) async {
        usePhoneSize(tester);
        final h = GamificationWidgetHarness(
          store: SandboxGamificationStore(seedDemoUser: true),
        );
        addTearDown(h.dispose);
        await h.notificationController.load();

        expect(h.notificationController.unreadCount, greaterThan(0));

        await tester.pumpWidget(h.mount(const NotificationsScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Notifications'), findsOneWidget);
        expect(
          find.text('Badge Earned: Gatekeeper of Zuweila'),
          findsOneWidget,
        );
        expect(find.text('Mark all read'), findsOneWidget);

        await tester.tap(find.text('Mark all read'));
        await tester.pumpAndSettle();

        expect(h.notificationController.unreadCount, 0);
      },
    );
  });
}
