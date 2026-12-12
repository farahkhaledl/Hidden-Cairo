import '../../controllers/auth_controller.dart';
import '../../controllers/auth_scope.dart';
import '../../core/routing/app_router.dart';
import '../../core/routing/app_routes.dart';
import '../profile/edit_profile_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import 'forgot_password_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'reset_password_screen.dart';

/// Registers Member 1's screens with the shared [AppRouter].
void registerAuthRoutes() {
  // Public
  AppRouter.register(
    AppRoutes.login,
    (_, __) => const LoginScreen(),
    protected: false,
  );
  AppRouter.register(
    AppRoutes.register,
    (_, __) => const RegisterScreen(),
    protected: false,
  );
  AppRouter.register(
    AppRoutes.forgotPassword,
    (_, args) =>
        ForgotPasswordScreen(initialEmail: args is String ? args : null),
    protected: false,
  );
  // Only meaningful during a recovery session (AuthGate shows it directly).
  // Opened any other way, e.g. a deep link or pushNamed, it falls back to
  // Forgot Password instead of showing a form that can't succeed.
  // AuthController.completePasswordReset enforces the same rule.
  AppRouter.register(
    AppRoutes.resetPassword,
    (context, __) =>
        AuthScope.read(context).auth.status == AuthStatus.passwordRecovery
            ? const ResetPasswordScreen()
            : const ForgotPasswordScreen(),
    protected: false,
  );

  // Protected (require a signed-in user)
  AppRouter.register(AppRoutes.profile, (_, __) => const ProfileScreen());
  AppRouter.register(AppRoutes.editProfile, (_, __) => EditProfileScreen());
  AppRouter.register(AppRoutes.settings, (_, __) => const SettingsScreen());
}
