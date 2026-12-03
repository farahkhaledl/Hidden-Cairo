import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/repositories/sandbox_gamification_store.dart';
import 'package:hidden_cairo/views/gamification/achievements_screen.dart';
import 'package:hidden_cairo/views/gamification/badges_screen.dart';

import '../helpers/gamification_widget_harness.dart';
import '../helpers/test_app.dart';

void main() {
  group('AchievementsScreen', () {
    testWidgets('displays achievements and filters between All, Unlocked, and In Progress',
        (tester) async {
      usePhoneSize(tester);
      final h = GamificationWidgetHarness(
        store: SandboxGamificationStore(seedDemoUser: true),
      );
      addTearDown(h.dispose);
      await h.gamificationController.load();

      await tester.pumpWidget(h.mount(const AchievementsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Achievements'), findsOneWidget);
      expect(find.text('First Footsteps'), findsOneWidget);
      expect(find.text('Quest Seeker'), findsOneWidget);

      // Filter to Unlocked only (First Footsteps is unlocked in demo seed)
      await tester.tap(find.text('Unlocked').first);
      await tester.pumpAndSettle();
      expect(find.text('First Footsteps'), findsOneWidget);
      expect(find.text('Quest Seeker'), findsNothing);

      // Filter to In Progress
      await tester.tap(find.text('In Progress'));
      await tester.pumpAndSettle();
      expect(find.text('First Footsteps'), findsNothing);
      expect(find.text('Quest Seeker'), findsOneWidget);
    });
  });

  group('BadgesScreen', () {
    testWidgets('renders earned and locked badges and lets user inspect & pin an earned badge',
        (tester) async {
      usePhoneSize(tester);
      final h = GamificationWidgetHarness(
        store: SandboxGamificationStore(seedDemoUser: true),
      );
      addTearDown(h.dispose);
      await h.gamificationController.load();

      // Unpin first so we can verify pinning from the UI
      await h.gamificationController.pinBadge(null);

      await tester.pumpWidget(h.mount(const BadgesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Badges'), findsOneWidget);
      expect(find.text('Al-Muizz Walker'), findsOneWidget);
      expect(find.text('Citadel Solver'), findsOneWidget);

      // Tap earned badge to open detail sheet and pin it
      await tester.tap(find.text('Al-Muizz Walker'));
      await tester.pumpAndSettle();

      expect(find.text('Pin to Profile'), findsOneWidget);
      await tester.tap(find.text('Pin to Profile'));
      await tester.pumpAndSettle();

      expect(h.gamificationController.pinnedBadge?.badge.code, 'muizz_walker');
    });
  });
}
