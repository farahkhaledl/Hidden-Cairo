import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../config/auth_config.dart';
import '../core/errors/app_exception.dart';
import '../core/errors/supabase_error_mapper.dart';
import '../models/auth_event.dart';
import '../models/user_profile.dart';
import 'supabase_service.dart';

/// Authentication contract used by controllers. Implementations throw
/// [AuthFailure] on any error, never raw Supabase exceptions.
abstract interface class AuthService {
  AuthUser? get currentUser;
  Stream<AuthEvent> get events;

  Future<void> signIn({required String email, required String password});
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
  });
  Future<void> resendConfirmation(String email);
  Future<void> sendPasswordReset(String email);

  /// Sets a new password for the signed-in (or password-recovery) session.
  Future<void> updatePassword(String newPassword);

  /// Re-checks the current password before a sensitive action.
  Future<void> verifyPassword(String password);

  /// Starts an email change. The address only changes after the user
  /// confirms via the link(s) Supabase emails.
  Future<void> requestEmailChange(String newEmail);

  Future<void> signOut();

  /// Permanently deletes the signed-in account (server-side RPC).
  Future<void> deleteAccount();
}

/// Supabase Auth implementation.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService({SupabaseClient? client})
      : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;
  GoTrueClient get _auth => _client.auth;

  static AuthUser? _toUser(User? u) {
    if (u == null) return null;
    return AuthUser(
      id: u.id,
      email: u.email ?? '',
      createdAt: DateTime.tryParse(u.createdAt)?.toLocal(),
      emailConfirmed: u.emailConfirmedAt != null,
      pendingEmail: u.newEmail,
    );
  }

  @override
  AuthUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Stream<AuthEvent> get events => _auth.onAuthStateChange.map((s) {
        final type = switch (s.event) {
          AuthChangeEvent.initialSession => AuthEventType.initial,
          AuthChangeEvent.signedIn => AuthEventType.signedIn,
          AuthChangeEvent.signedOut => AuthEventType.signedOut,
          AuthChangeEvent.passwordRecovery => AuthEventType.passwordRecovery,
          AuthChangeEvent.userUpdated => AuthEventType.userUpdated,
          AuthChangeEvent.tokenRefreshed => AuthEventType.tokenRefreshed,
          _ => AuthEventType.userUpdated,
        };
        return AuthEvent(type, _toUser(s.session?.user));
      }).handleError((Object e) => throw SupabaseErrorMapper.map(e));

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body().timeout(const Duration(seconds: 25));
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _auth.signInWithPassword(email: email, password: password));

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
  }) =>
      _guard(() async {
        final res = await _auth.signUp(
          email: email,
          password: password,
          emailRedirectTo: AuthConfig.authRedirect,
          // Read by the hc_member1_handle_new_user trigger to seed public.profiles.
          data: {'full_name': fullName},
        );
        // With email-enumeration protection, an existing address returns a
        // user with no identities instead of an error.
        final identities = res.user?.identities;
        if (res.session == null && identities != null && identities.isEmpty) {
          throw AuthFailure(AuthFailureKind.emailAlreadyRegistered);
        }
        return SignUpResult(needsEmailConfirmation: res.session == null);
      });

  @override
  Future<void> resendConfirmation(String email) => _guard(() => _auth.resend(
        type: OtpType.signup,
        email: email,
        emailRedirectTo: AuthConfig.authRedirect,
      ));

  @override
  Future<void> sendPasswordReset(String email) => _guard(
        () => _auth.resetPasswordForEmail(email,
            redirectTo: AuthConfig.authRedirect),
      );

  @override
  Future<void> updatePassword(String newPassword) =>
      _guard(() => _auth.updateUser(UserAttributes(password: newPassword)));

  @override
  Future<void> verifyPassword(String password) => _guard(() async {
        final email = _auth.currentUser?.email;
        if (email == null) throw AuthFailure(AuthFailureKind.sessionExpired);
        await _auth.signInWithPassword(email: email, password: password);
      });

  @override
  Future<void> requestEmailChange(String newEmail) => _guard(() => _auth.updateUser(
        UserAttributes(email: newEmail),
        emailRedirectTo: AuthConfig.authRedirect,
      ));

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Network failure while revoking: still clear the local session so the
      // user is signed out on this device.
      await _auth.signOut(scope: SignOutScope.local);
    }
  }

  @override
  Future<void> deleteAccount() async {
    // Only the RPC decides success. Once it has deleted the user, a failure
    // while clearing the local session must not be reported as "account not
    // deleted", so local sign-out is best-effort and outside the guard.
    await _guard(() => _client.rpc('delete_own_account'));
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // Session is invalid server-side anyway; AuthController marks the app
      // signed out regardless.
    }
  }
}
