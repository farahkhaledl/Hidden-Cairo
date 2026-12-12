import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_exception.dart';

/// Converts Supabase/IO exceptions into [AuthFailure]s.
///
/// Debug logging prints only the error *code/status*, never messages that
/// might echo emails, and never tokens or passwords.
abstract final class SupabaseErrorMapper {
  static AuthFailure map(Object error) {
    final failure = _map(error);
    if (kDebugMode) {
      debugPrint(
        '[auth] ${error.runtimeType} -> ${failure.kind} (${failure.debugCode ?? '-'})',
      );
    }
    return failure;
  }

  static AuthFailure _map(Object e) {
    if (e is AuthFailure) return e;
    if (e is SocketException || e is TimeoutException || e is HttpException) {
      return AuthFailure(AuthFailureKind.network);
    }
    if (e is AuthRetryableFetchException) {
      return AuthFailure(AuthFailureKind.network, debugCode: e.statusCode);
    }
    if (e is AuthWeakPasswordException) {
      return AuthFailure(AuthFailureKind.weakPassword, debugCode: e.code);
    }
    if (e is AuthException) {
      final code = e.code ?? '';
      final status = e.statusCode ?? '';
      final kind = switch (code) {
        'invalid_credentials' => AuthFailureKind.invalidCredentials,
        'email_not_confirmed' => AuthFailureKind.emailNotConfirmed,
        'user_already_exists' ||
        'email_exists' => AuthFailureKind.emailAlreadyRegistered,
        'weak_password' => AuthFailureKind.weakPassword,
        'same_password' => AuthFailureKind.samePassword,
        'over_request_rate_limit' ||
        'over_email_send_rate_limit' ||
        'over_sms_send_rate_limit' => AuthFailureKind.rateLimited,
        'session_expired' ||
        'session_not_found' ||
        'refresh_token_not_found' ||
        'refresh_token_already_used' ||
        'reauthentication_needed' => AuthFailureKind.sessionExpired,
        'signup_disabled' ||
        'email_provider_disabled' => AuthFailureKind.signupDisabled,
        _ =>
          status == '429'
              ? AuthFailureKind.rateLimited
              : (e is AuthSessionMissingException)
              ? AuthFailureKind.sessionExpired
              : AuthFailureKind.unknown,
      };
      return AuthFailure(kind, debugCode: code.isEmpty ? status : code);
    }
    if (e is PostgrestException) {
      final kind = switch (e.code) {
        '23505' => AuthFailureKind.usernameTaken, // unique_violation
        'PGRST116' => AuthFailureKind.notFound, // no rows for .single()
        '23514' =>
          AuthFailureKind.unknown, // check_violation (client validation missed)
        'PGRST301' ||
        '42501' => AuthFailureKind.sessionExpired, // JWT / RLS denied
        _ => AuthFailureKind.unknown,
      };
      return AuthFailure(kind, debugCode: e.code);
    }
    if (e is StorageException) {
      final kind = switch (e.statusCode) {
        '413' => AuthFailureKind.imageTooLarge,
        '415' => AuthFailureKind.invalidImage,
        '401' || '403' => AuthFailureKind.sessionExpired,
        _ => AuthFailureKind.uploadFailed,
      };
      return AuthFailure(kind, debugCode: e.statusCode);
    }
    return AuthFailure(AuthFailureKind.unknown);
  }
}
