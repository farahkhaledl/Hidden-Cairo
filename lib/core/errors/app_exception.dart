/// Base type for all application-level exceptions.
///
/// Services and repositories should catch low-level errors (network,
/// Supabase, parsing) and rethrow them as an [AppException] subtype so
/// controllers deal with one consistent error model.
sealed class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

/// Missing or invalid configuration (e.g. environment variables).
final class ConfigException extends AppException {
  const ConfigException(super.message, {super.cause});
}

/// Failure while talking to Supabase or another backend service.
final class ServiceException extends AppException {
  const ServiceException(super.message, {super.cause});
}

/// Any other unexpected failure.
final class UnknownException extends AppException {
  const UnknownException(super.message, {super.cause});
}

/// Categories of authentication / profile failures (Member 1 module).
enum AuthFailureKind {
  invalidCredentials,
  emailNotConfirmed,
  emailAlreadyRegistered,
  weakPassword,
  samePassword,
  rateLimited,
  network,
  sessionExpired,
  usernameTaken,
  invalidImage,
  imageTooLarge,
  uploadFailed,
  notFound,
  signupDisabled,
  unknown,
}

/// Typed, user-safe auth/profile failure.
///
/// [message] is always a friendly, non-technical sentence. Raw backend
/// messages are never shown (they can leak internal details). [debugCode]
/// keeps the backend error code for logs, never tokens or credentials.
final class AuthFailure extends AppException {
  AuthFailure(this.kind, {this.debugCode, String? message, super.cause})
      : super(message ?? defaultMessage(kind));

  final AuthFailureKind kind;
  final String? debugCode;

  static String defaultMessage(AuthFailureKind kind) => switch (kind) {
        AuthFailureKind.invalidCredentials =>
          'That email and password don’t match. Check them and try again.',
        AuthFailureKind.emailNotConfirmed =>
          'Please confirm your email first. We can resend the link.',
        AuthFailureKind.emailAlreadyRegistered =>
          'An account with this email already exists. Try logging in.',
        AuthFailureKind.weakPassword =>
          'That password is too weak. Try a longer one with mixed characters.',
        AuthFailureKind.samePassword =>
          'Your new password must be different from the current one.',
        AuthFailureKind.rateLimited =>
          'Too many attempts. Please wait a minute and try again.',
        AuthFailureKind.network =>
          'No connection. Check your internet and try again.',
        AuthFailureKind.sessionExpired =>
          'Your session has expired. Please log in again.',
        AuthFailureKind.usernameTaken => 'That username is already taken.',
        AuthFailureKind.invalidImage =>
          'Please choose a JPG, PNG or WebP image.',
        AuthFailureKind.imageTooLarge =>
          'That image is too large. Please choose one under 2 MB.',
        AuthFailureKind.uploadFailed =>
          'We couldn’t upload your photo. Please try again.',
        AuthFailureKind.notFound => 'We couldn’t find your profile.',
        AuthFailureKind.signupDisabled => 'New sign-ups are currently closed.',
        AuthFailureKind.unknown => 'Something went wrong. Please try again.',
      };

  @override
  String toString() =>
      'AuthFailure($kind${debugCode == null ? '' : ', $debugCode'})';
}
