import '../core/errors/app_exception.dart';

/// Centralized Supabase configuration.
///
/// Values are injected at build time via `--dart-define-from-file=.env`
/// (see `.env.example`). Only the publishable (anon) key belongs here —
/// the service-role key must never be shipped in the client.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;

  /// Throws a [ConfigException] if required values are missing.
  static void validate() {
    if (!isConfigured) {
      throw const ConfigException(
        'Supabase is not configured. Copy .env.example to .env, fill in '
        'SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY, then run with '
        '--dart-define-from-file=.env',
      );
    }
  }
}
