import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/models/gamification/gamification_event.dart';
import 'package:hidden_cairo/repositories/sandbox_gamification_store.dart';
import 'package:hidden_cairo/views/home/testing_home_screen.dart';

import '../helpers/gamification_widget_harness.dart';
import '../helpers/test_app.dart';

/// Full headless end-to-end journey navigating across all 8 Member 5 screens
/// from TestingHomeScreen.
void main() {
  testWidgets(
    'Member 5 full explorer journey across all 8 gamification & social screens',
    (tester) async {
      usePhoneSize(tester);
      final h = GamificationWidgetHarness(
        store: SandboxGamificationStore(seedDemoUser: false),
      );
      addTearDown(h.dispose);
      await h.profileController.load();
      await h.gamificationController.load();
      await h.notificationController.load();
      await h.leaderboardController.load();

      await tester.pumpWidget(
        h.mount(const TestingHomeScreen(), withProfileExtensions: true),
      );
      await tester.pumpAndSettle();

      // 1. Complete 3 quests and discover 3 landmarks to earn XP, level up,
      //    unlock an achievement & badge, and complete monthly challenges
      //    ("Whispers of the Minarets" needs 3 quests).
      for (var i = 1; i <= 3; i++) {
        await h.gamificationController.trackEvent(
          GamificationEvent.questCompleted(
            questId: 'journey-q$i',
            questTitle: 'Citadel Secrets $i',
          ),
        );
      }
      for (var i = 1; i <= 3; i++) {
        await h.gamificationController.trackEvent(
          GamificationEvent.landmarkDiscovered(
            landmarkId: 'journey-lm-$i',
            landmarkName: 'Cairo Gate $i',
          ),
        );
      }
      await tester.pumpAndSettle();

      // 2. Open Explorer Dashboard
      await tester.tap(find.text('Explorer Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('Explorer Dashboard'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 3. Open XP & Level Progress
      await tester.tap(find.text('XP & Level Progress'));
      await tester.pumpAndSettle();
      expect(find.text('XP & Level Progress'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 4. Open Achievements
      await tester.tap(find.text('Achievements'));
      await tester.pumpAndSettle();
      expect(find.text('First Footsteps'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 5. Open Badges and pin Al-Muizz Walker
      await tester.ensureVisible(find.text('Badges'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Badges'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gatekeeper of Zuweila'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pin to Profile'));
      await tester.pumpAndSettle();
      expect(
        h.gamificationController.pinnedBadge?.badge.code,
        'bab_zuweila_sentry',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 6. Open Leaderboard and toggle Weekly
      await tester.scrollUntilVisible(
        find.text('Leaderboard'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Leaderboard'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('This Week'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 7. Open Monthly Challenges and claim completed Quest challenge
      await tester.scrollUntilVisible(
        find.text('Monthly Challenges'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Monthly Challenges'));
      await tester.pumpAndSettle();
      // Let the "pinned to your profile" notice from step 5 disappear first:
      // it covers the bottom of the screen, where the Claim button is.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Claim +180 XP'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Claim +180 XP'));
      await tester.pumpAndSettle();
      expect(find.text('Claimed'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 8. Open Streaks and perform Daily Check-In
      await tester.scrollUntilVisible(
        find.text('Streaks'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Streaks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check In Today'));
      await tester.pumpAndSettle();
      expect(find.text('Checked In Today'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 9. Open Notifications and mark all read
      await tester.scrollUntilVisible(
        find.text('Notifications'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();
      expect(find.text('Mark all read'), findsOneWidget);
      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(h.notificationController.unreadCount, 0);
    },
  );
}
