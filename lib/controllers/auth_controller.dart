import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../core/utils/validators.dart';
import '../models/auth_event.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

enum AuthStatus {
  /// Restoring a persisted session on startup.
  unknown,
  signedOut,
  signedIn,

  /// User opened a password-reset link; must set a new password.
  passwordRecovery,
}

/// Outcome of [AuthController.deleteAccount].
class AccountDeletionResult {
  const AccountDeletionResult({required this.filesRemoved});

  /// False when the account was deleted but some of the user's profile-photo
  /// files could not be removed from storage.
  final bool filesRemoved;
}

/// A protected route someone tried to open while signed out; reopened after
/// login.
class PendingRoute {
  const PendingRoute(this.name, [this.arguments]);
  final String name;
  final Object? arguments;
}

/// Owns authentication state and actions.
///
/// PUBLIC API FOR OTHER MODULES (Members 2–5):
///  * [userId] / [requireUserId] — the signed-in Supabase user id.
///  * [isSignedIn], [status], [user] (email, created date).
///  * It is a [ChangeNotifier]: listen to react to login/logout.
/// Get it with `AuthScope.of(context).auth` or `context.auth`.
class AuthController extends ChangeNotifier {
  AuthController(this._service);

  final AuthService _service;
  StreamSubscription<AuthEvent>? _sub;

  AuthStatus _status = AuthStatus.unknown;
  AuthUser? _user;
  PendingRoute? _pendingRoute;
  final Map<String, Future<Object?>> _inFlight = {};

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  bool get isSignedIn => _status == AuthStatus.signedIn && _user != null;
  String? get userId => isSignedIn ? _user!.id : null;

  /// For repositories in other modules that must have a user.
  String requireUserId() =>
      userId ?? (throw AuthFailure(AuthFailureKind.sessionExpired));

  /// Call once at startup. The persisted session (if any) was already
  /// restored by Supabase.initialize; this mirrors it and subscribes.
  void start() {
    final existing = _service.currentUser;
    _apply(
      existing == null ? AuthStatus.signedOut : AuthStatus.signedIn,
      existing,
    );
    _sub = _service.events.listen(
      _onEvent,
      onError: (Object _) {
        // Errors arrive here for a revoked/expired refresh token and also for
        // an invalid or expired email link (reset/confirm). Only sign out if
        // Supabase really has no session; a bad link must not log out a user
        // whose session is still valid.
        if (_service.currentUser != null) return;
        _linkError = AuthFailure(
          AuthFailureKind.sessionExpired,
          message:
              'That link is invalid or has expired. Please request a new one.',
        );
        _apply(AuthStatus.signedOut, null);
        notifyListeners(); // even if the status was already signedOut
      },
    );
  }

  AuthFailure? _linkError;

  /// One-time error from a failed email link; returns it once, then null.
  AuthFailure? takeLinkError() {
    final e = _linkError;
    _linkError = null;
    return e;
  }

  void _onEvent(AuthEvent e) {
    switch (e.type) {
      case AuthEventType.passwordRecovery:
        _apply(AuthStatus.passwordRecovery, e.user);
      case AuthEventType.signedOut:
        _apply(AuthStatus.signedOut, null);
      case AuthEventType.initial ||
          AuthEventType.signedIn ||
          AuthEventType.tokenRefreshed ||
          AuthEventType.userUpdated:
        if (e.user == null) {
          _apply(AuthStatus.signedOut, null);
        } else if (_status == AuthStatus.passwordRecovery) {
          // Stay in recovery until a new password is saved.
          _user = e.user;
          notifyListeners();
        } else {
          _apply(AuthStatus.signedIn, e.user);
        }
    }
  }

  void _apply(AuthStatus s, AuthUser? u) {
    final changed =
        s != _status ||
        u?.id != _user?.id ||
        u?.email != _user?.email ||
        u?.pendingEmail != _user?.pendingEmail ||
        u?.emailConfirmed != _user?.emailConfirmed;
    _status = s;
    _user = u;
    if (changed) notifyListeners();
  }

  /// Runs [op] once: a second call while the first is pending returns the
  /// same future, so double taps can never send duplicate auth requests.
  Future<T> _once<T>(String key, Future<T> Function() op) {
    final existing = _inFlight[key];
    if (existing != null) return existing.then((v) => v as T);
    // Block body on purpose: `=> _inFlight.remove(key)` would return the
    // removed future (f itself), and whenComplete would wait on it forever.
    final f = op().whenComplete(() {
      _inFlight.remove(key);
    });
    _inFlight[key] = f;
    return f;
  }

  bool isBusy(String key) => _inFlight.containsKey(key);

  // ---- Actions --------------------------------------------------------

  Future<void> signIn(String email, String password) =>
      _once('signIn', () async {
        await _service.signIn(
          email: Validators.normaliseEmail(email),
          password: password,
        );
        _apply(AuthStatus.signedIn, _service.currentUser);
      });

  Future<SignUpResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) => _once('signUp', () async {
    final r = await _service.signUp(
      email: Validators.normaliseEmail(email),
      password: password,
      fullName: Validators.collapseSpaces(fullName),
    );
    if (!r.needsEmailConfirmation) {
      _apply(AuthStatus.signedIn, _service.currentUser);
    }
    return r;
  });

  Future<void> resendConfirmation(String email) => _once(
    'resend',
    () => _service.resendConfirmation(Validators.normaliseEmail(email)),
  );

  Future<void> sendPasswordReset(String email) => _once(
    'reset',
    () => _service.sendPasswordReset(Validators.normaliseEmail(email)),
  );

  /// Finishes the reset-link flow.
  ///
  /// Only allowed while Supabase has put the app in [AuthStatus.passwordRecovery]
  /// (the user opened a genuine reset link). Opening `/reset-password`
  /// directly, or calling this from a normal session, is rejected; signed-in
  /// users change their password through [changePassword], which re-checks
  /// the current password.
  Future<void> completePasswordReset(String newPassword) =>
      _once('completeReset', () async {
        if (_status != AuthStatus.passwordRecovery) {
          throw AuthFailure(
            AuthFailureKind.sessionExpired,
            message:
                'This password reset link is no longer valid. '
                'Please request a new one.',
          );
        }
        await _service.updatePassword(newPassword);
        _apply(AuthStatus.signedIn, _service.currentUser);
      });

  /// Leaves the recovery flow without changing the password.
  Future<void> cancelPasswordReset() => signOut();

  /// Change password from Settings: re-verifies the current password first.
  Future<void> changePassword({
    required String current,
    required String next,
  }) => _once('changePassword', () async {
    if (current == next) throw AuthFailure(AuthFailureKind.samePassword);
    await _service.verifyPassword(current);
    await _service.updatePassword(next);
  });

  Future<void> requestEmailChange(String newEmail) => _once('email', () async {
    final email = Validators.normaliseEmail(newEmail);
    if (email == _user?.email) {
      throw AuthFailure(
        AuthFailureKind.unknown,
        message: 'That is already your email address.',
      );
    }
    await _service.requestEmailChange(email);
    _user = _service.currentUser ?? _user;
    notifyListeners();
  });

  Future<void> signOut() => _once('signOut', () async {
    await _service.signOut();
    _apply(AuthStatus.signedOut, null);
  });

  /// Deletes the account after re-entering the password.
  ///
  /// [cleanup] runs after verification and before deletion (removing the
  /// user's storage objects, which the database cannot cascade).
  ///
  /// Partial failures are reported, never hidden:
  ///  * wrong password → throws, nothing is touched;
  ///  * cleanup fails → the account is still deleted (a user who asked to be
  ///    deleted must not stay registered because of a storage hiccup), and
  ///    the result says `filesRemoved: false` so the UI can tell them;
  ///  * the delete RPC fails → throws, and the user stays signed in with an
  ///    intact account.
  Future<AccountDeletionResult> deleteAccount(
    String password, {
    Future<void> Function()? cleanup,
  }) => _once('delete', () async {
    await _service.verifyPassword(password);
    var filesRemoved = true;
    if (cleanup != null) {
      try {
        await cleanup();
      } catch (_) {
        // Not logged: errors here can contain storage paths (user ids).
        filesRemoved = false;
      }
    }
    await _service.deleteAccount();
    _apply(AuthStatus.signedOut, null);
    return AccountDeletionResult(filesRemoved: filesRemoved);
  });

  // ---- Route guard support -------------------------------------------

  void rememberPendingRoute(PendingRoute r) => _pendingRoute = r;

  PendingRoute? takePendingRoute() {
    final r = _pendingRoute;
    _pendingRoute = null;
    return r;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
