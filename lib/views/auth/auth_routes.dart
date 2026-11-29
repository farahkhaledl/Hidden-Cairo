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
  AppRouter.register(AppRoutes.login, (_, __) => const LoginScreen(), protected: false);
  AppRouter.register(AppRoutes.register, (_, __) => const RegisterScreen(), protected: false);
  AppRouter.register(
    AppRoutes.forgotPassword,
    (_, args) => ForgotPasswordScreen(initialEmail: args is String ? args : null),
    protected: false,
  );
  // Reachable only during a recovery session; AuthGate shows it directly.
  AppRouter.register(AppRoutes.resetPassword, (_, __) => const ResetPasswordScreen(), protected: false);

  // Protected (require a signed-in user)
  AppRouter.register(AppRoutes.profile, (_, __) => const ProfileScreen());
  AppRouter.register(AppRoutes.editProfile, (_, __) => EditProfileScreen());
  AppRouter.register(AppRoutes.settings, (_, __) => const SettingsScreen());
}
