import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../core/errors/app_exception.dart';
import 'secure_session_storage.dart';

/// Single entry point for the Supabase client.
///
/// Repositories depend on this service instead of touching
/// `Supabase.instance` directly, keeping backend access in one place.
class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();

  bool _initialized = false;

  /// Initializes Supabase. Call once from `main()` before `runApp`.
  Future<void> initialize() async {
    if (_initialized) return;
    SupabaseConfig.validate();
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
        authOptions: FlutterAuthClientOptions(
          // PKCE: deep-link callbacks carry a one-time code, not tokens.
          authFlowType: AuthFlowType.pkce,
          // Session tokens in Keychain/Keystore, not plain SharedPreferences.
          localStorage: SecureSessionStorage(),
        ),
        debug: false, // never log auth traffic/tokens
      );
      _initialized = true;
    } catch (e) {
      throw ServiceException('Failed to initialize Supabase', cause: e);
    }
  }

  bool get isInitialized => _initialized;

  SupabaseClient get client {
    if (!_initialized) {
      throw const ServiceException('Supabase has not been initialized');
    }
    return Supabase.instance.client;
  }
}
