/// Route names used across Hidden Cairo.
///
/// Member 1 owns the auth/profile names below. Other members add their own
/// names here and register builders with [AppRouter.register].
abstract final class AppRoutes {
  /// Root: [AuthGate] decides between Login and the signed-in home.
  static const String root = '/';

  // Member 1 — Authentication & User Profile
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String settings = '/settings';

  // Member 2 — Exploration & Map
  static const String explore = '/explore';
  static const String categories = '/categories';
  static const String nearby = '/nearby';
  static const String filter = '/filter';
  static const String search = '/search';
  static const String locationDetails = '/location';
}
