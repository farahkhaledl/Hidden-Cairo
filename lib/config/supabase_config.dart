import 'dart:convert';

import '../core/errors/app_exception.dart';

/// Centralized Supabase configuration.
///
/// Values are injected at build time via `--dart-define-from-file=.env`
/// (see `.env.example`). Only the publishable (anon) key belongs here —
/// the service-role key must never be shipped in the client.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;

  /// Throws a [ConfigException] if required values are missing, or if a
  /// secret / service-role key was supplied by mistake.
  static void validate() {
    if (!isConfigured) {
      throw const ConfigException(
        'Supabase is not configured. Copy .env.example to .env, fill in '
        'SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY, then run with '
        '--dart-define-from-file=.env',
      );
    }
    if (isSecretKey(publishableKey)) {
      throw const ConfigException(
        'A secret/service-role key was supplied to the app. '
        'Use the publishable (anon) key only.',
      );
    }
  }

  /// Detects new-style secret keys (`sb_secret_…`) and legacy JWT keys whose
  /// `role` claim is `service_role`.
  static bool isSecretKey(String key) {
    if (key.startsWith('sb_secret_')) return true;
    final parts = key.split('.');
    if (parts.length != 3) return false;
    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final claims = jsonDecode(payload);
      return claims is Map && claims['role'] == 'service_role';
    } catch (_) {
      return false;
    }
  }
}
