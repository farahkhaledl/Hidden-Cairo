import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/controllers/auth_controller.dart';
import 'package:hidden_cairo/controllers/auth_scope.dart';
import 'package:hidden_cairo/controllers/profile_controller.dart';
import 'package:hidden_cairo/core/routing/app_router.dart';
import 'package:hidden_cairo/core/routing/app_routes.dart';
import 'package:hidden_cairo/core/theme/hc_theme.dart';
import 'package:hidden_cairo/views/auth/auth_gate.dart';
import 'package:hidden_cairo/views/auth/auth_routes.dart';
import 'package:hidden_cairo/views/profile/profile_extensions.dart';

import 'fakes.dart';

/// Wires fakes into the real controllers, scope, router and theme.
class TestHarness {
  TestHarness({bool signedIn = false, bool confirmEmail = false})
      : auth = FakeAuthService(
            signedInAs: signedIn ? testUser() : null, requireEmailConfirmation: confirmEmail),
        repo = FakeProfileRepository(),
        storage = FakeAvatarStorage() {
    authController = AuthController(auth)..start();
    profileController =
        ProfileController(auth: authController, repository: repo, storage: storage);
  }

  final FakeAuthService auth;
  final FakeProfileRepository repo;
  final FakeAvatarStorage storage;
  late final AuthController authController;
  late final ProfileController profileController;

  /// Full app with AuthGate at the root (navigation tests).
  Widget app({WidgetBuilder? home}) {
    AppRouter.reset();
    registerAuthRoutes();
    return AuthScope(
      auth: authController,
      profile: profileController,
      child: MaterialApp(
        theme: HcTheme.dark(),
        home: AuthGate(
          signedInBuilder: home ?? (_) => const Scaffold(body: Text('HOME')),
        ),
        onGenerateRoute: (s) =>
            AppRouter.onGenerateRoute(s, auth: authController, loginRoute: AppRoutes.login),
      ),
    );
  }

  /// A single screen inside the scope (screen tests).
  Widget screen(Widget child) {
    AppRouter.reset();
    registerAuthRoutes();
    return AuthScope(
      auth: authController,
      profile: profileController,
      child: MaterialApp(
        theme: HcTheme.dark(),
        home: child,
        onGenerateRoute: (s) =>
            AppRouter.onGenerateRoute(s, auth: authController, loginRoute: AppRoutes.login),
      ),
    );
  }

  void dispose() {
    profileController.dispose();
    authController.dispose();
    ProfileExtensions.reset();
  }
}

/// Phone-sized surface so layouts match a real device.
void usePhoneSize(WidgetTester tester, {Size size = const Size(390, 844)}) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}
