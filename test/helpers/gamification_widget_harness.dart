import 'package:flutter/material.dart';
import 'package:hidden_cairo/controllers/auth_scope.dart';
import 'package:hidden_cairo/controllers/gamification_scope.dart';
import 'package:hidden_cairo/core/routing/app_router.dart';
import 'package:hidden_cairo/core/routing/app_routes.dart';
import 'package:hidden_cairo/core/theme/hc_theme.dart';
import 'package:hidden_cairo/repositories/sandbox_gamification_store.dart';
import 'package:hidden_cairo/views/auth/auth_routes.dart';
import 'package:hidden_cairo/views/gamification/gamification_profile_extensions.dart';
import 'package:hidden_cairo/views/gamification/gamification_routes.dart';
import 'package:hidden_cairo/views/profile/profile_extensions.dart';

import 'gamification_fakes.dart';

/// Extends [GamificationTestHarness] with full Flutter widget-tree mounting
/// (AuthScope + GamificationScope + AppRouter + ProfileExtensions).
class GamificationWidgetHarness extends GamificationTestHarness {
  GamificationWidgetHarness({
    super.signedIn = true,
    super.store,
  }) : modeHolder = GamificationDataModeHolder(
          initial: GamificationDataMode.sandbox,
        );

  final GamificationDataModeHolder modeHolder;

  Widget mount(Widget child, {bool withProfileExtensions = false}) {
    AppRouter.reset();
    registerAuthRoutes();
    registerGamificationRoutes();
    ProfileExtensions.reset();
    if (withProfileExtensions) {
      registerGamificationProfileExtensions();
    }
    return AuthScope(
      auth: authController,
      profile: profileController,
      child: GamificationScope(
        gamification: gamificationController,
        leaderboard: leaderboardController,
        notifications: notificationController,
        dataModeHolder: modeHolder,
        child: MaterialApp(
          theme: HcTheme.dark(),
          home: child,
          onGenerateRoute: (s) => AppRouter.onGenerateRoute(
            s,
            auth: authController,
            loginRoute: AppRoutes.login,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    ProfileExtensions.reset();
    super.dispose();
  }
}

