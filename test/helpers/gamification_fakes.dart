import 'package:hidden_cairo/controllers/auth_controller.dart';
import 'package:hidden_cairo/controllers/gamification_controller.dart';
import 'package:hidden_cairo/controllers/leaderboard_controller.dart';
import 'package:hidden_cairo/controllers/notification_controller.dart';
import 'package:hidden_cairo/controllers/profile_controller.dart';
import 'package:hidden_cairo/repositories/sandbox_gamification_store.dart';

import 'fakes.dart';

/// Controller-level test harness wiring Member 1 fakes + Member 5 sandbox store
/// into the real controllers without pulling in UI screens.
class GamificationTestHarness {
  GamificationTestHarness({
    bool signedIn = true,
    SandboxGamificationStore? store,
  })  : auth = FakeAuthService(signedInAs: signedIn ? testUser() : null),
        profileRepo = FakeProfileRepository(),
        storage = FakeAvatarStorage(),
        store = store ?? SandboxGamificationStore(seedDemoUser: false) {
    authController = AuthController(auth)..start();
    profileController = ProfileController(
      auth: authController,
      repository: profileRepo,
      storage: storage,
    );
    notificationController = NotificationController(
      auth: authController,
      repository: this.store,
    );
    leaderboardController = LeaderboardController(
      auth: authController,
      repository: this.store,
      storage: storage,
    );
    gamificationController = GamificationController(
      auth: authController,
      repository: this.store,
      onDataMutated: () async {
        await Future.wait([
          notificationController.load(),
          leaderboardController.load(),
        ]);
      },
    );
  }

  final FakeAuthService auth;
  final FakeProfileRepository profileRepo;
  final FakeAvatarStorage storage;
  final SandboxGamificationStore store;

  late final AuthController authController;
  late final ProfileController profileController;
  late final GamificationController gamificationController;
  late final LeaderboardController leaderboardController;
  late final NotificationController notificationController;

  void dispose() {
    gamificationController.dispose();
    leaderboardController.dispose();
    notificationController.dispose();
    profileController.dispose();
    authController.dispose();
  }
}
