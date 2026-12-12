import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/core/constants/cairo_locations.dart';
import 'package:hidden_cairo/core/routing/app_router.dart';
import 'package:hidden_cairo/models/quests/quest_progress.dart';
import 'package:hidden_cairo/services/quest_photo_picker.dart';
import 'package:hidden_cairo/views/explore/location_details_screen.dart';
import 'package:hidden_cairo/views/quests/quest_list_screen.dart';
import 'package:hidden_cairo/views/quests/widgets/quest_ambience.dart';

import '../helpers/quest_fakes.dart';
import '../helpers/test_app.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  if (f.evaluate().isEmpty) {
    // Lazily built list rows: scroll until the row exists.
    await tester.scrollUntilVisible(
      f,
      250,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

/// Taps the Spot-the-Detail picture at [point] (0..1 of the picture).
Future<void> tapPicture(WidgetTester tester, Offset point) async {
  final image = find.byKey(const ValueKey('spot-image'));
  await tester.ensureVisible(image);
  await tester.pumpAndSettle();
  final r = tester.getRect(image);
  await tester.tapAt(
    r.topLeft + Offset(r.width * point.dx, r.height * point.dy),
  );
  await tester.pumpAndSettle();
}

/// Plays the quest's current step through the controller (test setup).
Future<void> playStepDirectly(QuestTestHarness h, String q) async {
  final step = h.quests.currentStep(q)!;
  await h.quests.solveClue(q, step.id);
  final answer = correctAnswerFor(step.challenge);
  if (answer == null) {
    await h.quests.submitPhoto(q, step.id, fakeJpeg());
  } else {
    await h.quests.submitChallenge(q, step.id, answer);
  }
  await h.quests.advance(q);
}

void main() {
  late QuestTestHarness h;
  setUp(() => h = QuestTestHarness());
  tearDown(() {
    h.dispose();
    AppRouter.reset();
  });

  testWidgets('Quest List shows adventures, filters and locked quests', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(h.mount(const QuestListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Hidden Cairo Quests'), findsOneWidget);
    expect(find.text('The Architect\'s Eye'), findsOneWidget);
    expect(
      find.text('0 of ${h.quests.quests.length} quests completed'),
      findsOneWidget,
    );

    // Filter to In Progress → empty state with a way back.
    await tapText(tester, 'In Progress');
    expect(find.textContaining('No quests in progress'), findsOneWidget);
    await tapText(tester, 'Show all quests');
    expect(find.text('The Architect\'s Eye'), findsOneWidget);

    // Locked quest explains what unlocks it and can't be started.
    await tapText(tester, 'The Gatekeeper\'s Riddle');
    expect(find.textContaining('Locked. Complete'), findsOneWidget);
    expect(find.text('MISSION BRIEFING'), findsOneWidget);
    await tester.tap(find.text('Locked').last, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(h.quests.progressFor('zuweila_southern_gate'), isNull);
  });

  testWidgets(
    'Spot, match and order: retries, back keeps progress, XP once, results',
    (tester) async {
      usePhoneSize(tester);
      const q = 'sultan_hassan_portal';
      await tester.pumpWidget(h.mount(const QuestListScreen()));
      await tester.pumpAndSettle();

      await tapText(tester, 'The Architect\'s Eye');
      await tapText(tester, 'Start Quest');

      // Clue: short, visual, nothing to type, tap-to-reveal hint.
      expect(find.text('The Grand Portal'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      await tapText(tester, 'Reveal a hint');
      expect(find.textContaining('Hint: Look low and central'), findsOneWidget);
      await tapText(tester, 'Start: Spot the Detail');

      // Spot the Detail: a miss is a friendly retry, a hit solves.
      expect(find.text('FIND THIS'), findsOneWidget);
      await tapPicture(tester, const Offset(.08, .08));
      expect(find.textContaining('Not there.'), findsOneWidget);
      expect(h.quests.progressFor(q)!.resultFor('portal_spot').attempts, 1);
      await tapPicture(tester, const Offset(.5, .7));
      expect(find.textContaining('Detail Spotted!'), findsOneWidget);
      await tapText(tester, 'Continue');

      // Completion: celebration + verified fact; no XP before it's granted.
      expect(find.text('Detail Spotted!'), findsOneWidget);
      expect(find.text('DISCOVERY UNLOCKED'), findsOneWidget);
      expect(find.textContaining('Commissioned in 1356 CE'), findsOneWidget);
      expect(find.textContaining('+150 XP'), findsNothing);

      // Back out mid-quest: progress is kept and Continue resumes here.
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Continue Quest'), findsOneWidget);
      final solvedRow = find.text('Spot the Detail · solved');
      await tester.scrollUntilVisible(
        solvedRow,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(solvedRow, findsOneWidget);
      await tapText(tester, 'Continue Quest');
      await tapText(tester, 'Next clue');

      // Match the Pairs: a wrong pair flashes, correct pairs lock.
      await tapText(tester, 'Start: Match the Pairs');
      await tapText(tester, 'Four iwans');
      await tapText(tester, 'Commissioned the mosque');
      expect(find.text('0 of 3 matched'), findsOneWidget);
      await tapText(tester, 'Four iwans');
      await tapText(tester, 'One for each Sunni school of law');
      await tapText(tester, 'Sultan al-Nasir Hasan');
      await tapText(tester, 'Commissioned the mosque');
      expect(find.text('2 of 3 matched'), findsOneWidget);
      await tapText(tester, 'Al-Rifa\'i Mosque');
      await tapText(tester, 'Stands directly across from it');
      expect(find.textContaining('All Matched!'), findsOneWidget);
      await tapText(tester, 'Continue');
      await tapText(tester, 'Next clue');

      // Put It in Order: a wrong order says how close it was, then resets.
      await tapText(tester, 'Start: Put It in Order');
      await tapText(tester, 'The mosque is largely completed');
      await tapText(tester, 'A minaret collapses during construction');
      await tapText(tester, 'Sultan al-Nasir Hasan commissions the mosque');
      expect(
        find.textContaining('of 3 were in the right place'),
        findsOneWidget,
      );
      await tapText(tester, 'Sultan al-Nasir Hasan commissions the mosque');
      await tapText(tester, 'A minaret collapses during construction');
      await tapText(tester, 'The mosque is largely completed');
      expect(find.textContaining('Perfect Order!'), findsOneWidget);
      await tapText(tester, 'Continue');
      await tapText(tester, 'Finish quest');

      // Results: saved progress, XP once, discoveries.
      expect(find.text('Quest Complete'), findsOneWidget);
      expect(find.text('+150 XP'), findsOneWidget);
      final discoveries = find.text('DISCOVERIES UNLOCKED');
      await tester.scrollUntilVisible(
        discoveries,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(discoveries, findsOneWidget);
      expect(find.textContaining('Commissioned in 1356 CE'), findsOneWidget);
      expect(h.rewards.map((e) => e.referenceId), ['quest:$q']);

      await tapText(tester, 'All quests');
      final header = find.text(
        '1 of ${h.quests.quests.length} quests completed',
      );
      await tester.scrollUntilVisible(
        header,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(header, findsOneWidget);
    },
  );

  testWidgets('Map hunt and quick choice: wrong picks explain, then solve', (
    tester,
  ) async {
    usePhoneSize(tester);
    // Map pins animate forever unless motion is reduced.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    const q = 'citadel_seat_of_power';
    await h.quests.load();
    await h.quests.startQuest(q);
    await h.quests.solveClue(q, 'find_fortress');

    await tester.pumpWidget(h.mount(const QuestListScreen()));
    await tester.pumpAndSettle();
    await tapText(tester, 'Secrets Behind the Walls');
    await tapText(tester, 'Continue Quest');

    expect(
      find.text('Find the pin beside the fortress walls.'),
      findsOneWidget,
    );
    final azhar = find.byKey(const ValueKey('map-pin-al_azhar_mosque'));
    await tester.ensureVisible(azhar);
    await tester.pumpAndSettle();
    await tester.tap(azhar);
    await tester.pumpAndSettle();
    expect(find.textContaining('That pin is Al-Azhar Mosque'), findsOneWidget);

    final citadel = find.byKey(const ValueKey('map-pin-saladin_citadel'));
    await tester.ensureVisible(citadel);
    await tester.pumpAndSettle();
    await tester.tap(citadel);
    await tester.pumpAndSettle();
    expect(find.textContaining('Found It!'), findsOneWidget);
    await tapText(tester, 'Continue');
    expect(find.textContaining('Muqattam Hills'), findsOneWidget);
    await tapText(tester, 'Next clue');

    // Quick Choice: only two short options, retry with no penalty.
    await tapText(tester, 'Start: Quick Choice');
    expect(find.text('Select an answer to continue'), findsOneWidget);
    await tapText(tester, 'About 70 years');
    await tapText(tester, 'Check answer');
    expect(find.textContaining('Not quite.'), findsOneWidget);
    await tapText(tester, 'Try again');
    await tapText(tester, 'Nearly 700 years');
    await tapText(tester, 'Check answer');
    expect(find.textContaining('Correct!'), findsOneWidget);
    expect(
      h.quests.progressFor(q)!.resultFor('seat_of_power').outcome,
      StepOutcome.success,
    );
  });

  testWidgets('Find the clue, then photo hunt with cancel, note and submit', (
    tester,
  ) async {
    usePhoneSize(tester);
    const q = 'rifai_royal_resting_place';
    await h.quests.load();
    await h.quests.startQuest(q);
    await h.quests.solveClue(q, 'neighbour_find');

    await tester.pumpWidget(h.mount(const QuestListScreen()));
    await tester.pumpAndSettle();
    await tapText(tester, 'Echoes in Stone');
    await tapText(tester, 'Continue Quest');

    // Find the Clue: names stay hidden until a card is ruled out.
    expect(find.text('Sultan Hassan Mosque'), findsNothing);
    await tapText(tester, 'A');
    expect(find.textContaining('That’s Mosque of Ibn Tulun'), findsOneWidget);
    await tapText(tester, 'B');
    expect(find.text('Sultan Hassan Mosque'), findsOneWidget);
    expect(find.textContaining('Clue Found!'), findsOneWidget);
    await tapText(tester, 'Continue');

    // Play the match step via the controller, then open the photo step.
    final match = h.quests.questById(q)!.stepById('royal_match')!;
    await h.quests.advance(q);
    await h.quests.solveClue(q, match.id);
    await h.quests.submitChallenge(
      q,
      match.id,
      correctAnswerFor(match.challenge)!,
    );
    await h.quests.advance(q);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Continue Quest');
    await tapText(tester, 'Start: Photo Hunt');

    expect(
      find.text('Shoot only where photography is allowed'),
      findsOneWidget,
    );

    // Cancelled picker: nothing changes, no crash.
    h.picker.queue.add(null);
    await tester.tap(find.byTooltip('Choose from gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Submit Photo'), findsNothing);

    // Permission denied: clear message.
    h.picker.throwNext = PlatformException(code: 'camera_access_denied');
    await tester.tap(find.bySemanticsLabel('Take photo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Camera access is off'), findsOneWidget);

    // Pick → preview → optional note is validated → submit.
    h.picker.queue.add(PickedQuestPhoto(bytes: fakeJpeg(), name: 'col.jpg'));
    await tester.tap(find.byTooltip('Choose from gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Retake'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'see www.example.com');
    await tapText(tester, 'Submit Photo');
    expect(find.text('Links aren’t allowed in field notes.'), findsOneWidget);
    expect(h.repo.photos, isEmpty);

    await tester.enterText(find.byType(TextFormField), 'Gilded ceiling');
    await tapText(tester, 'Submit Photo');
    expect(find.text('Submit this photo?'), findsOneWidget);
    await tester.tap(find.text('Submit').last);
    await tester.pumpAndSettle();

    expect(find.text('Photo Submitted'), findsOneWidget);
    expect(
      find.text('Saved for review · not automatically verified'),
      findsOneWidget,
    );
    final r = h.quests.progressFor(q)!.resultFor('interior_photo');
    expect(r.outcome, StepOutcome.pendingReview);
    expect(r.note, 'Gilded ceiling');

    await tapText(tester, 'Finish quest');
    expect(find.text('Quest Complete'), findsOneWidget);
    expect(find.text('Photo submitted · pending review'), findsOneWidget);
    expect(h.rewards, hasLength(1));
  });

  testWidgets('Member 2 Location Details opens this area\'s quests', (
    tester,
  ) async {
    usePhoneSize(tester);
    // Unlock Bab Zuweila's quest by finishing Al-Muizz Street first.
    const muizz = 'muizz_fatimid_spine';
    await h.quests.load();
    await h.quests.startQuest(muizz);
    for (var i = 0; i < 3; i++) {
      await playStepDirectly(h, muizz);
    }
    expect(h.quests.progressFor(muizz)!.isCompleted, isTrue);

    final location = CairoLocations.byId('bab_zuweila')!;
    await tester.pumpWidget(h.mount(LocationDetailsScreen(location: location)));
    await tester.pumpAndSettle();

    await tapText(tester, 'Open Quest');
    expect(find.text('Quests at Bab Zuweila'), findsOneWidget);
    expect(find.text('The Gatekeeper\'s Riddle'), findsOneWidget);
    expect(find.text('The Architect\'s Eye'), findsNothing);
  });

  testWidgets(
    'Background ambience moves, respects reduce motion and TickerMode',
    (tester) async {
      usePhoneSize(tester);
      Future<bool> animating(Widget home, {required bool reduce}) async {
        await tester.pumpWidget(h.mount(home, reduceMotion: reduce));
        await tester.pump();
        final state = tester.state<QuestAmbienceState>(
          find.byType(QuestAmbience),
        );
        final before = state.progress;
        await tester.pump(const Duration(seconds: 2));
        return state.progress != before;
      }

      expect(
        await animating(const QuestListScreen(), reduce: false),
        isTrue,
        reason: 'gold dust drifts when motion is allowed',
      );
      expect(find.byType(QuestAmbience), findsOneWidget);
      await tester.pump(QuestAmbience.cycle ~/ 2); // no errors mid-cycle

      expect(
        await animating(const QuestListScreen(), reduce: true),
        isFalse,
        reason: 'reduce motion draws a still frame',
      );
      expect(
        await animating(
          const TickerMode(enabled: false, child: QuestListScreen()),
          reduce: false,
        ),
        isFalse,
        reason: 'hidden tabs (TickerMode off) stop the ticker',
      );
    },
  );
}
