import 'dart:async';

import 'package:flutter/foundation.dart';

import 'app_exception.dart';

/// Central place for converting and reporting errors.
abstract final class ErrorHandler {
  /// Converts any thrown object into an [AppException].
  static AppException map(Object error) {
    if (error is AppException) return error;
    return UnknownException(error.toString(), cause: error);
  }

  /// Logs an error. Swap in a crash-reporting service here later.
  static void report(Object error, [StackTrace? stackTrace]) {
    debugPrint('[HiddenCairo] ${map(error)}');
    if (stackTrace != null) debugPrintStack(stackTrace: stackTrace);
  }

  /// Hooks framework and platform errors into [report].
  static void registerGlobalHandlers() {
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      report(details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      report(error, stack);
      return true;
    };
  }

  /// Runs [body] inside a guarded zone that reports uncaught errors.
  static void runGuarded(FutureOr<void> Function() body) {
    runZonedGuarded(body, report);
  }
}
