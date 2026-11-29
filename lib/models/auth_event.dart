import 'user_profile.dart';

/// Auth events the app reacts to (subset of Supabase's AuthChangeEvent).
enum AuthEventType {
  initial,
  signedIn,
  signedOut,
  passwordRecovery,
  userUpdated,
  tokenRefreshed,
}

class AuthEvent {
  const AuthEvent(this.type, this.user);
  final AuthEventType type;
  final AuthUser? user;
}

class SignUpResult {
  const SignUpResult({required this.needsEmailConfirmation});

  /// True when "Confirm email" is enabled in Supabase: no session exists
  /// until the user opens the confirmation link.
  final bool needsEmailConfirmation;
}
