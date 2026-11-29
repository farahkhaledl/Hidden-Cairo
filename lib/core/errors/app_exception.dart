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
