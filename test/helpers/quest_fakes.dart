import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:hidden_cairo/controllers/auth_controller.dart';
import 'package:hidden_cairo/controllers/auth_scope.dart';
import 'package:hidden_cairo/controllers/profile_controller.dart';
import 'package:hidden_cairo/controllers/quest_controller.dart';
import 'package:hidden_cairo/controllers/quest_scope.dart';
import 'package:hidden_cairo/core/routing/app_router.dart';
import 'package:hidden_cairo/core/routing/app_routes.dart';
import 'package:hidden_cairo/core/theme/hc_motion.dart';
import 'package:hidden_cairo/core/theme/hc_theme.dart';
import 'package:hidden_cairo/models/gamification/gamification_event.dart';
import 'package:hidden_cairo/models/quests/quest.dart';
import 'package:hidden_cairo/repositories/quest_repository.dart';
import 'package:hidden_cairo/services/quest_photo_picker.dart';
import 'package:hidden_cairo/views/auth/auth_routes.dart';
import 'package:hidden_cairo/views/quests/quest_routes.dart';

import 'fakes.dart';

/// Smallest byte string that passes the JPEG magic-number check.
Uint8List fakeJpeg([int size = 128]) {
  final b = Uint8List(size);
  b[0] = 0xFF;
  b[1] = 0xD8;
  b[2] = 0xFF;
  return b;
}

/// The answer that solves [challenge] (null for photo steps).
ChallengeAnswer? correctAnswerFor(QuestChallenge challenge) =>
    switch (challenge) {
      QuizChallenge(:final correctIndex) => ChoiceAnswer(correctIndex),
      FindClueChallenge(:final correctIndex) => ChoiceAnswer(correctIndex),
      SpotDetailChallenge(:final targets) => SpotAnswer(targets.first.center),
      MatchPairsChallenge(:final pairs) => MatchAnswer({
        for (var i = 0; i < pairs.length; i++) i: i,
      }),
      OrderChallenge(:final items) => OrderAnswer([
        for (var i = 0; i < items.length; i++) i,
      ]),
      MapHuntChallenge(:final targetLocationId) => MapAnswer(targetLocationId),
      PhotoChallenge() => null,
    };

/// Picker that returns queued results (`null` = the user cancelled).
class FakeQuestPhotoPicker implements QuestPhotoPicker {
  final List<PickedQuestPhoto?> queue = [];
  Object? throwNext;
  int calls = 0;

  @override
  Future<PickedQuestPhoto?> pick(PhotoSource source) async {
    calls++;
    final t = throwNext;
    if (t != null) {
      throwNext = null;
      throw t;
    }
    if (queue.isEmpty) return null;
    return queue.removeAt(0);
  }
}

/// Wires Member 1 fakes + an in-memory quest repository into the real
/// controllers, and records every XP event sent to the gamification module.
class QuestTestHarness {
  QuestTestHarness({bool signedIn = true, this.failReward = false})
    : auth = FakeAuthService(signedInAs: signedIn ? testUser() : null),
      repo = InMemoryQuestRepository(),
      picker = FakeQuestPhotoPicker() {
    authController = AuthController(auth)..start();
    profileController = ProfileController(
      auth: authController,
      repository: FakeProfileRepository(),
      storage: FakeAvatarStorage(),
    );
    quests = QuestController(
      auth: authController,
      repository: repo,
      rewardSink: (event) async {
        if (failReward) throw StateError('offline');
        rewards.add(event);
      },
    );
  }

  final FakeAuthService auth;
  final InMemoryQuestRepository repo;
  final FakeQuestPhotoPicker picker;
  final List<GamificationEvent> rewards = [];
  bool failReward;

  late final AuthController authController;
  late final ProfileController profileController;
  late final QuestController quests;

  /// Quest screens have endless ambient motion, so tests run with reduce
  /// motion on (otherwise `pumpAndSettle` never settles). Ambience tests
  /// pass `reduceMotion: false` and pump frames manually.
  Widget mount(Widget home, {bool reduceMotion = true}) {
    AppRouter.reset();
    registerAuthRoutes();
    registerQuestRoutes();
    return AuthScope(
      auth: authController,
      profile: profileController,
      child: QuestScope(
        controller: quests,
        photoPicker: picker,
        child: ReduceMotionScope(
          reduce: reduceMotion,
          child: MaterialApp(
            theme: HcTheme.dark(),
            home: home,
            onGenerateRoute:
                (s) => AppRouter.onGenerateRoute(
                  s,
                  auth: authController,
                  loginRoute: AppRoutes.login,
                ),
          ),
        ),
      ),
    );
  }

  void dispose() {
    quests.dispose();
    profileController.dispose();
    authController.dispose();
  }
}
