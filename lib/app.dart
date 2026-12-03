import 'package:flutter/material.dart';

import 'controllers/auth_controller.dart';
import 'controllers/auth_scope.dart';
import 'controllers/profile_controller.dart';
import 'core/routing/app_router.dart';
import 'core/routing/app_routes.dart';
import 'core/theme/hc_theme.dart';
import 'repositories/profile_repository.dart';
import 'services/auth_service.dart';
import 'services/avatar_storage_service.dart';
import 'views/auth/auth_gate.dart';
import 'views/auth/auth_routes.dart';
import 'views/explore/explore_routes.dart';
import 'views/explore/explore_shell.dart';

/// Root widget: theme, auth/profile state, and the guarded route table.
///
/// Other members: register your screens next to `registerAuthRoutes()` and
/// swap [SignedInPlaceholder] for the real Home/app shell.
class HiddenCairoApp extends StatefulWidget {
  const HiddenCairoApp({super.key, this.authController, this.profileController});

  /// Injection points for tests; production builds the Supabase-backed ones.
  final AuthController? authController;
  final ProfileController? profileController;

  @override
  State<HiddenCairoApp> createState() => _HiddenCairoAppState();
}

class _HiddenCairoAppState extends State<HiddenCairoApp> {
  late final AuthController _auth;
  late final ProfileController _profile;

  @override
  void initState() {
    super.initState();
    if (!AppRouter.isRegistered(AppRoutes.login)) registerAuthRoutes();
    if (!AppRouter.isRegistered(AppRoutes.explore)) registerExploreRoutes();

    _auth = widget.authController ?? (AuthController(SupabaseAuthService())..start());
    _profile = widget.profileController ??
        ProfileController(
          auth: _auth,
          repository: SupabaseProfileRepository(),
          storage: SupabaseAvatarStorageService(),
        );
  }

  @override
  void dispose() {
    if (widget.profileController == null) _profile.dispose();
    if (widget.authController == null) _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      auth: _auth,
      profile: _profile,
      child: MaterialApp(
        title: 'Hidden Cairo',
        debugShowCheckedModeBanner: false,
        theme: HcTheme.dark(),
        darkTheme: HcTheme.dark(),
        themeMode: ThemeMode.dark,
        home: AuthGate(signedInBuilder: (_) => const ExploreShell()),
        onGenerateRoute: (settings) => AppRouter.onGenerateRoute(
          settings,
          auth: _auth,
          loginRoute: AppRoutes.login,
        ),
      ),
    );
  }
}
