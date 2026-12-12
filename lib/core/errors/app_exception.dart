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
    AuthFailureKind.invalidImage => 'Please choose a JPG, PNG or WebP image.',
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

/// Categories of gamification & social failures (Member 5 module).
enum GamificationFailureKind {
  unauthenticated,
  challengeNotCompleted,
  challengeAlreadyClaimed,
  badgeNotEarned,
  notFound,
  network,
  unknown,
}

/// Typed, user-safe failure thrown by Member 5 repositories and controllers.
final class GamificationFailure extends AppException {
  GamificationFailure(this.kind, {this.debugCode, String? message, super.cause})
    : super(message ?? defaultMessage(kind));

  final GamificationFailureKind kind;
  final String? debugCode;

  static String defaultMessage(GamificationFailureKind kind) => switch (kind) {
    GamificationFailureKind.unauthenticated =>
      'Please log in to view your explorer progress.',
    GamificationFailureKind.challengeNotCompleted =>
      'Finish this challenge before claiming its XP reward.',
    GamificationFailureKind.challengeAlreadyClaimed =>
      'You have already claimed this challenge reward.',
    GamificationFailureKind.badgeNotEarned =>
      'Unlock this badge before pinning it to your profile.',
    GamificationFailureKind.notFound =>
      'We couldn’t find that item. Pull to refresh and try again.',
    GamificationFailureKind.network =>
      'No connection. Check your internet and try again.',
    GamificationFailureKind.unknown =>
      'Something went wrong loading your progress. Please try again.',
  };

  @override
  String toString() =>
      'GamificationFailure($kind${debugCode == null ? '' : ', $debugCode'})';
}

/// Categories of quest & challenge failures (Member 3 module).
enum QuestFailureKind {
  unauthenticated,
  questLocked,
  notFound,
  stepNotReady,
  invalidAnswer,
  invalidImage,
  imageTooLarge,
  uploadFailed,
  network,
  unknown,
}

/// Typed, user-safe failure thrown by Member 3 repositories and controllers.
final class QuestFailure extends AppException {
  QuestFailure(this.kind, {this.debugCode, String? message, super.cause})
    : super(message ?? defaultMessage(kind));

  final QuestFailureKind kind;
  final String? debugCode;

  static String defaultMessage(QuestFailureKind kind) => switch (kind) {
    QuestFailureKind.unauthenticated =>
      'Please log in to start and save quests.',
    QuestFailureKind.questLocked =>
      'Complete the earlier quest first to unlock this one.',
    QuestFailureKind.notFound =>
      'We couldn’t find that quest. Go back and try again.',
    QuestFailureKind.stepNotReady =>
      'Finish the current step before moving on.',
    QuestFailureKind.invalidAnswer => 'Choose an answer first.',
    QuestFailureKind.invalidImage => 'Please choose a JPG, PNG or WebP photo.',
    QuestFailureKind.imageTooLarge =>
      'That photo is too large. Please choose one under 5 MB.',
    QuestFailureKind.uploadFailed =>
      'We couldn’t send your photo. Please try again.',
    QuestFailureKind.network =>
      'No connection. Check your internet and try again.',
    QuestFailureKind.unknown =>
      'Something went wrong with this quest. Please try again.',
  };

  @override
  String toString() =>
      'QuestFailure($kind${debugCode == null ? '' : ', $debugCode'})';
}

/// Categories of historical-collection failures (Member 4 module).
enum CollectionFailureKind {
  unauthenticated,
  notFound,
  invalidImage,
  imageTooLarge,
  uploadFailed,
  setupMissing,
  network,
  unknown,
}

/// Typed, user-safe failure thrown by Member 4 repositories and controllers.
final class CollectionFailure extends AppException {
  CollectionFailure(this.kind, {this.debugCode, String? message, super.cause})
    : super(message ?? defaultMessage(kind));

  final CollectionFailureKind kind;
  final String? debugCode;

  static String defaultMessage(CollectionFailureKind kind) => switch (kind) {
    CollectionFailureKind.unauthenticated =>
      'Please log in to see your Cairo collection.',
    CollectionFailureKind.notFound =>
      'We couldn’t find that landmark or memory.',
    CollectionFailureKind.invalidImage =>
      'Please choose a JPG, PNG or WebP photo.',
    CollectionFailureKind.imageTooLarge =>
      'That photo is too large. Please choose one under 5 MB.',
    CollectionFailureKind.uploadFailed =>
      'We couldn’t save your photo. Please try again.',
    CollectionFailureKind.setupMissing =>
      'The collection database isn’t set up yet. Run the Member 4 '
          'migration (20261213120000_member4_collection.sql) in Supabase.',
    CollectionFailureKind.network =>
      'No connection. Check your internet and try again.',
    CollectionFailureKind.unknown =>
      'Something went wrong with your collection. Please try again.',
  };

  @override
  String toString() =>
      'CollectionFailure($kind${debugCode == null ? '' : ', $debugCode'})';
}
