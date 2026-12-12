import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/core/constants/cairo_locations.dart';
import 'package:hidden_cairo/core/constants/cairo_quests.dart';
import 'package:hidden_cairo/core/errors/app_exception.dart';
import 'package:hidden_cairo/models/auth_event.dart';
import 'package:hidden_cairo/models/gamification/xp_progress.dart';
import 'package:hidden_cairo/models/quests/quest.dart';
import 'package:hidden_cairo/models/quests/quest_progress.dart';
import 'package:hidden_cairo/repositories/quest_repository.dart';

import '../helpers/quest_fakes.dart';

/// Plays the current step of [questId] correctly (or with a photo).
Future<void> playStep(QuestTestHarness h, String questId) async {
  final c = h.quests;
  final step = c.currentStep(questId)!;
  await c.solveClue(questId, step.id);
  final answer = correctAnswerFor(step.challenge);
  if (answer == null) {
    await c.submitPhoto(questId, step.id, fakeJpeg());
  } else {
    expect((await c.submitChallenge(questId, step.id, answer)).correct, isTrue);
  }
}

/// Plays every step of [questId] and finishes it.
Future<void> playQuest(QuestTestHarness h, String questId) async {
  final c = h.quests;
  await c.startQuest(questId);
  for (var i = 0; i < c.questById(questId)!.steps.length; i++) {
    await playStep(h, questId);
    await c.advance(questId);
  }
}

Matcher failsWith(QuestFailureKind kind) =>
    throwsA(isA<QuestFailure>().having((f) => f.kind, 'kind', kind));

void main() {
  group('Quest catalog', () {
    const areas = {
      'sultan_hassan_mosque',
      'saladin_citadel',
      'al_muizz_street',
      'bab_zuweila',
      'al_azhar_mosque',
      'mosque_of_ibn_tulun',
      'al_rifai_mosque',
    };
    final steps = [
      for (final q in CairoQuests.all)
        for (final s in q.steps) (q, s),
    ];

    test('one distinct quest per area, only the seven areas', () {
      final used = CairoQuests.all.map((q) => q.locationId).toList();
      expect(used.toSet(), areas);
      expect(used, hasLength(areas.length), reason: 'one quest per area');
      expect(CairoQuests.all.map((q) => q.title).toSet(), hasLength(7));
      for (final q in CairoQuests.all) {
        expect(CairoLocations.byId(q.locationId), isNotNull, reason: q.id);
      }
    });

    test('ids are unique and match the database checks', () {
      final ids = CairoQuests.all.map((q) => q.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final q in CairoQuests.all) {
        expect(RegExp(r'^[a-z0-9_]{3,64}$').hasMatch(q.id), isTrue);
        final stepIds = q.steps.map((s) => s.id).toList();
        expect(stepIds.toSet().length, stepIds.length, reason: q.id);
        for (final s in stepIds) {
          expect(RegExp(r'^[a-z0-9_]{1,64}$').hasMatch(s), isTrue, reason: s);
        }
        for (final pre in q.prerequisiteQuestIds) {
          expect(CairoQuests.byId(pre), isNotNull, reason: '${q.id} → $pre');
        }
      }
    });

    test('treasure hunt, not an exam: ≥80% interactive, varied, short', () {
      final interactive =
          steps.where((e) => e.$2.challenge.type.isInteractive).length;
      expect(interactive / steps.length, greaterThanOrEqualTo(0.8));
      final mechanics = {for (final e in steps) e.$2.challenge.type};
      expect(mechanics, containsAll(QuestChallengeType.values));
      for (final q in CairoQuests.all) {
        expect(q.steps.length, inInclusiveRange(2, 4), reason: q.id);
        expect(q.mechanics.length, greaterThanOrEqualTo(2), reason: q.id);
        expect(q.quizStepCount, lessThanOrEqualTo(1), reason: q.id);
      }
      for (final (_, s) in steps) {
        expect(s.clue.text.length, lessThanOrEqualTo(80), reason: s.id);
        expect(s.challenge.prompt.length, lessThanOrEqualTo(80), reason: s.id);
      }
    });

    test('every step reveals a verified fact from its landmark', () {
      for (final (q, s) in steps) {
        final fact = q.factFor(s);
        expect(fact, isNotNull, reason: '${q.id}/${s.id}');
        expect(q.location!.historicalFacts, contains(fact));
      }
    });

    test('challenge payloads are valid and solvable', () {
      for (final (q, s) in steps) {
        final ch = s.challenge;
        final why = '${q.id}/${s.id}';
        switch (ch) {
          case QuizChallenge():
            expect(ch.options.length, inInclusiveRange(2, 3), reason: why);
            expect(ch.correctIndex, inInclusiveRange(0, ch.options.length - 1));
          case FindClueChallenge():
            expect(ch.choices, hasLength(ch.locationIds.length), reason: why);
            expect(ch.locationIds.length, inInclusiveRange(2, 4));
            expect(ch.correctIndex, inInclusiveRange(0, ch.choices.length - 1));
          case SpotDetailChallenge():
            expect(
              CairoLocations.all.map((l) => l.image),
              contains(ch.image),
              reason: why,
            );
            for (final t in ch.targets) {
              expect(t.left >= 0 && t.top >= 0, isTrue, reason: why);
              expect(t.right <= 1 && t.bottom <= 1, isTrue, reason: why);
              expect(t.isEmpty, isFalse, reason: why);
            }
          case MatchPairsChallenge():
            expect(ch.pairs.length, inInclusiveRange(3, 5), reason: why);
            final shown = ch.rightDisplayOrder;
            expect(shown.toSet(), hasLength(ch.pairs.length));
            for (var i = 0; i < shown.length; i++) {
              expect(shown[i], isNot(i), reason: '$why: card beside partner');
            }
          case OrderChallenge():
            expect(ch.items.length, inInclusiveRange(3, 4), reason: why);
            final shown = ch.displayOrder;
            expect(shown.toSet(), hasLength(ch.items.length));
            for (var i = 0; i < shown.length; i++) {
              expect(shown[i], isNot(i), reason: '$why: starts solved');
            }
          case MapHuntChallenge():
            expect(
              CairoLocations.mapPositions.keys,
              contains(ch.targetLocationId),
              reason: why,
            );
          case PhotoChallenge():
            expect(ch.instruction, isNotEmpty);
        }
        final answer = correctAnswerFor(ch);
        if (answer != null) {
          expect(ch.isWellFormed(answer), isTrue, reason: why);
          expect(ch.check(answer), isTrue, reason: why);
        }
      }
    });

    test('challenge rules reject wrong and malformed answers', () {
      const spot = SpotDetailChallenge(
        prompt: 'p',
        image: 'i',
        targets: [Rect.fromLTRB(.4, .4, .6, .6)],
      );
      expect(spot.check(const SpotAnswer(Offset(.5, .5))), isTrue);
      expect(spot.check(const SpotAnswer(Offset(.62, .5))), isTrue);
      expect(spot.check(const SpotAnswer(Offset(.1, .1))), isFalse);
      expect(spot.isWellFormed(const SpotAnswer(Offset(1.5, .5))), isFalse);
      expect(spot.isWellFormed(const ChoiceAnswer(0)), isFalse);

      const match = MatchPairsChallenge(
        prompt: 'p',
        pairs: [MatchPair('a', '1'), MatchPair('b', '2'), MatchPair('c', '3')],
      );
      expect(match.check(const MatchAnswer({0: 1, 1: 0, 2: 2})), isFalse);
      expect(match.isWellFormed(const MatchAnswer({0: 0})), isFalse);

      const order = OrderChallenge(prompt: 'p', items: ['a', 'b', 'c']);
      expect(order.check(const OrderAnswer([1, 0, 2])), isFalse);
      expect(order.correctPositions(const [1, 0, 2]), 1);
      expect(order.isWellFormed(const OrderAnswer([0, 0, 1])), isFalse);

      const map = MapHuntChallenge(
        prompt: 'p',
        targetLocationId: 'bab_zuweila',
      );
      expect(map.check(const MapAnswer('al_azhar_mosque')), isFalse);
      expect(map.isWellFormed(const MapAnswer('nowhere')), isFalse);
    });
  });

  group('QuestController', () {
    late QuestTestHarness h;
    setUp(() async {
      h = QuestTestHarness();
      await h.quests.load();
    });
    tearDown(() => h.dispose());

    test('statuses: available, locked behind prerequisites', () {
      final c = h.quests;
      expect(
        c.statusFor(c.questById('sultan_hassan_portal')!),
        QuestStatus.available,
      );
      expect(
        c.statusFor(c.questById('zuweila_southern_gate')!),
        QuestStatus.locked,
      );
      expect(c.missingPrerequisites(c.questById('zuweila_southern_gate')!), [
        'The Street of Stories',
      ]);
    });

    test('locked quests cannot be started', () async {
      await expectLater(
        h.quests.startQuest('zuweila_southern_gate'),
        failsWith(QuestFailureKind.questLocked),
      );
      expect(h.quests.progressFor('zuweila_southern_gate'), isNull);
    });

    test('starting twice resumes instead of restarting', () async {
      final c = h.quests;
      const q = 'rifai_royal_resting_place';
      await c.startQuest(q);
      await c.solveClue(q, 'neighbour_find');
      final saves = h.repo.saveCalls;
      final again = await c.startQuest(q);
      expect(again.resultFor('neighbour_find').clueSolved, isTrue);
      expect(h.repo.saveCalls, saves, reason: 'no new write on resume');
      expect(c.statusFor(c.questById(q)!), QuestStatus.inProgress);
    });

    test('progress survives reload (resume after restart)', () async {
      const q = 'azhar_light_of_learning';
      await h.quests.startQuest(q);
      await playStep(h, q);
      await h.quests.advance(q);
      await h.quests.load();
      final p = h.quests.progressFor(q)!;
      expect(p.currentStepIndex, 1);
      expect(p.resultFor('milestones_match').outcome, StepOutcome.success);
    });

    test('saved rows for retired quests are ignored on load', () async {
      await h.repo.saveProgress(
        h.authController.userId!,
        QuestProgress.started('sultan_hassan_minaret', DateTime(2026)),
      );
      await h.quests.load();
      expect(h.quests.progressFor('sultan_hassan_minaret'), isNull);
      expect(h.quests.completedQuestCount, 0);
    });

    test(
      'spot the detail: misses retry, a hit solves and unlocks a fact',
      () async {
        final c = h.quests;
        const q = 'tulun_spiral_minaret';
        await c.startQuest(q);
        final miss = await c.submitChallenge(
          q,
          'spiral_spot',
          const SpotAnswer(Offset(.05, .95)),
        );
        expect(miss.correct, isFalse);
        expect(miss.fact, isNull);
        expect(
          c.progressFor(q)!.resultFor('spiral_spot').outcome,
          StepOutcome.failed,
        );

        final hit = await c.submitChallenge(
          q,
          'spiral_spot',
          const SpotAnswer(Offset(.64, .3)),
        );
        expect(hit.correct, isTrue);
        expect(hit.attempts, 2);
        expect(hit.fact, contains('spiral'));
      },
    );

    test('malformed answers are rejected without changing progress', () async {
      final c = h.quests;
      const q = 'sultan_hassan_portal';
      await c.startQuest(q);
      await expectLater(
        c.submitChallenge(q, 'portal_spot', const ChoiceAnswer(0)),
        failsWith(QuestFailureKind.invalidAnswer),
      );
      await expectLater(
        c.submitChallenge(q, 'features_match', const MatchAnswer({0: 0})),
        failsWith(QuestFailureKind.invalidAnswer),
      );
      expect(c.progressFor(q)!.resultFor('portal_spot').attempts, 0);
      expect(c.progressFor(q)!.resultFor('features_match').attempts, 0);
    });

    test(
      'match, order and map hunt validate with the challenge rules',
      () async {
        final c = h.quests;
        const q = 'sultan_hassan_portal';
        await c.startQuest(q);
        final wrongMatch = await c.submitChallenge(
          q,
          'features_match',
          const MatchAnswer({0: 1, 1: 0, 2: 2}),
        );
        expect(wrongMatch.correct, isFalse);
        final wrongOrder = await c.submitChallenge(
          q,
          'build_order',
          const OrderAnswer([2, 1, 0]),
        );
        expect(wrongOrder.correct, isFalse);
        final rightOrder = await c.submitChallenge(
          q,
          'build_order',
          const OrderAnswer([0, 1, 2]),
        );
        expect(rightOrder.correct, isTrue);

        const citadel = 'citadel_seat_of_power';
        await c.startQuest(citadel);
        final wrongPin = await c.submitChallenge(
          citadel,
          'find_fortress',
          const MapAnswer('al_azhar_mosque'),
        );
        expect(wrongPin.correct, isFalse);
        final rightPin = await c.submitChallenge(
          citadel,
          'find_fortress',
          const MapAnswer('saladin_citadel'),
        );
        expect(rightPin.correct, isTrue);
      },
    );

    test('quick choice requires an answer; success is final', () async {
      final c = h.quests;
      const q = 'citadel_seat_of_power';
      await c.startQuest(q);
      await playStep(h, q);
      await c.advance(q);
      await expectLater(
        c.submitQuizAnswer(q, 'seat_of_power', null),
        failsWith(QuestFailureKind.invalidAnswer),
      );
      await expectLater(
        c.submitQuizAnswer(q, 'seat_of_power', 7),
        failsWith(QuestFailureKind.invalidAnswer),
      );
      final wrong = await c.submitQuizAnswer(q, 'seat_of_power', 0);
      expect(wrong.correct, isFalse);
      final right = await c.submitQuizAnswer(q, 'seat_of_power', 1);
      expect(right.correct, isTrue);
      expect(right.attempts, 2);

      // Re-submitting after success changes nothing.
      final again = await c.submitQuizAnswer(q, 'seat_of_power', 0);
      expect(again.correct, isTrue);
      final r = c.progressFor(q)!.resultFor('seat_of_power');
      expect(r.attempts, 2);
      expect(r.selectedOptionIndex, 1);
    });

    test('photo steps cannot be graded as interactive answers', () async {
      final c = h.quests;
      const q = 'rifai_royal_resting_place';
      await c.startQuest(q);
      await expectLater(
        c.submitChallenge(q, 'interior_photo', const ChoiceAnswer(0)),
        failsWith(QuestFailureKind.notFound),
      );
    });

    test('cannot advance before the step is done', () async {
      await h.quests.startQuest('sultan_hassan_portal');
      await expectLater(
        h.quests.advance('sultan_hassan_portal'),
        failsWith(QuestFailureKind.stepNotReady),
      );
    });

    test(
      'quest completes only after all steps; XP requested exactly once',
      () async {
        final c = h.quests;
        final completions = <String>[];
        c.addCompletionListener((e) => completions.add(e.quest.id));

        const q = 'muizz_fatimid_spine';
        await playQuest(h, q);

        final p = c.progressFor(q)!;
        expect(p.isCompleted, isTrue);
        expect(p.xpGranted, isTrue);
        expect(p.completedAt, isNotNull);
        expect(h.rewards, hasLength(1));
        expect(h.rewards.single.referenceId, 'quest:$q');
        expect(h.rewards.single.xpAmount, 200);
        expect(h.rewards.single.source, XpSource.questCompletion);
        expect(completions, [q]);

        // Revisiting / re-answering / re-tapping never re-awards.
        final again = await c.advance(q);
        expect(again.xpAwarded, 0);
        expect(await c.retryReward(q), 0);
        final match = c.questById(q)!.stepById('street_match')!.challenge;
        await c.submitChallenge(q, 'street_match', correctAnswerFor(match)!);
        expect(h.rewards, hasLength(1));
        expect(completions, hasLength(1));

        // ...and the follow-up quest unlocks.
        expect(
          c.statusFor(c.questById('zuweila_southern_gate')!),
          QuestStatus.available,
        );
      },
    );

    test('double-tapping Finish shares one operation and one reward', () async {
      final c = h.quests;
      const q = 'azhar_light_of_learning';
      await c.startQuest(q);
      await playStep(h, q);
      await c.advance(q);
      await playStep(h, q);
      await c.advance(q);
      await playStep(h, q);

      final results = await Future.wait([c.advance(q), c.advance(q)]);
      expect(results.where((r) => r.questCompleted), hasLength(2));
      expect(h.rewards, hasLength(1));
    });

    test('double-tapping an answer shares one save', () async {
      final c = h.quests;
      const q = 'sultan_hassan_portal';
      await c.startQuest(q);
      final saves = h.repo.saveCalls;
      const hit = SpotAnswer(Offset(.5, .7));
      await Future.wait([
        c.submitChallenge(q, 'portal_spot', hit),
        c.submitChallenge(q, 'portal_spot', hit),
      ]);
      expect(h.repo.saveCalls, saves + 1);
      expect(c.progressFor(q)!.resultFor('portal_spot').attempts, 1);
    });

    test('photo submission is pending review, never re-uploaded', () async {
      final c = h.quests;
      const q = 'rifai_royal_resting_place';
      await c.startQuest(q);
      for (var i = 0; i < 2; i++) {
        await playStep(h, q);
        await c.advance(q);
      }

      final r = await c.submitPhoto(
        q,
        'interior_photo',
        fakeJpeg(),
        note: '  Gilded ceiling  ',
      );
      expect(r.outcome, StepOutcome.pendingReview);
      expect(r.note, 'Gilded ceiling');
      expect(r.photoPath, startsWith('${h.authController.userId}/$q/'));
      expect(h.repo.photos, hasLength(1));

      final again = await c.submitPhoto(q, 'interior_photo', fakeJpeg());
      expect(again.photoPath, r.photoPath);
      expect(h.repo.photos, hasLength(1));
    });

    test('photos are validated by content', () async {
      final c = h.quests;
      const q = 'tulun_spiral_minaret';
      await c.startQuest(q);
      for (var i = 0; i < 2; i++) {
        await playStep(h, q);
        await c.advance(q);
      }
      await expectLater(
        c.submitPhoto(q, 'minaret_photo', notAnImage(200)),
        failsWith(QuestFailureKind.invalidImage),
      );
      expect(
        c.progressFor(q)!.resultFor('minaret_photo').outcome,
        StepOutcome.notStarted,
      );
    });

    test(
      'a failed reward keeps the quest complete and can be retried',
      () async {
        h.failReward = true;
        const q = 'azhar_light_of_learning';
        await playQuest(h, q);
        final c = h.quests;
        expect(c.progressFor(q)!.isCompleted, isTrue);
        expect(c.progressFor(q)!.xpGranted, isFalse);
        expect(h.rewards, isEmpty);

        h.failReward = false;
        expect(await c.retryReward(q), 150);
        expect(c.progressFor(q)!.xpGranted, isTrue);
        expect(h.rewards, hasLength(1));
      },
    );

    test('a failed save rolls back local progress', () async {
      h.repo.failNext = QuestFailure(QuestFailureKind.network);
      await expectLater(
        h.quests.startQuest('sultan_hassan_portal'),
        throwsA(isA<QuestFailure>()),
      );
      expect(h.quests.progressFor('sultan_hassan_portal'), isNull);
    });

    test('signing out clears progress', () async {
      await h.quests.startQuest('sultan_hassan_portal');
      h.auth.emit(AuthEventType.signedOut);
      await Future<void>.delayed(Duration.zero);
      expect(h.quests.progressFor('sultan_hassan_portal'), isNull);
    });
  });

  test('QuestProgress round-trips through a database row', () {
    final p = QuestProgress.started(
          'sultan_hassan_portal',
          DateTime(2026, 12, 1),
        )
        .withResult(
          const StepResult(
            stepId: 'portal_spot',
            clueSolved: true,
            outcome: StepOutcome.success,
            attempts: 2,
            selectedOptionIndex: 1,
            note: 'note',
          ),
        )
        .copyWith(currentStepIndex: 1);
    final back = QuestProgress.fromRow({...p.toRow(), 'user_id': 'u'});
    expect(back.currentStepIndex, 1);
    expect(back.isCompleted, isFalse);
    final r = back.resultFor('portal_spot');
    expect(r.outcome, StepOutcome.success);
    expect(r.attempts, 2);
    expect(r.selectedOptionIndex, 1);
    expect(r.note, 'note');
  });

  test('QuestPhotoValidator rejects oversized and non-image bytes', () {
    expect(() => QuestPhotoValidator.validate(fakeJpeg()), returnsNormally);
    expect(
      () => QuestPhotoValidator.validate(
        fakeJpeg(QuestPhotoValidator.maxBytes + 1),
      ),
      failsWith(QuestFailureKind.imageTooLarge),
    );
  });
}

/// Bytes with no image magic number.
Uint8List notAnImage(int n) => fakeJpeg(n)..[0] = 0x00;
