/// Auth/profile module configuration (Member 1).
///
/// Supabase URL + key stay in [SupabaseConfig]; this file only holds the
/// values specific to authentication and profile photos.
abstract final class AuthConfig {
  /// Deep link Supabase sends users back to after email confirmation and
  /// password reset. Must be:
  ///  1. added in Supabase Dashboard → Authentication → URL Configuration →
  ///     Redirect URLs, and
  ///  2. registered in AndroidManifest.xml / Info.plist (see README).
  static const String authRedirect = String.fromEnvironment(
    'AUTH_REDIRECT_URL',
    defaultValue: 'io.hiddencairo.app://auth-callback',
  );

  /// Private Storage bucket for profile photos (see migration).
  static const String avatarsBucket = 'avatars';

  /// Signed avatar URLs expire after this many seconds.
  static const int signedUrlTtlSeconds = 60 * 60;
}
