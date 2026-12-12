import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../theme/hc_motion.dart';

typedef RouteBodyBuilder =
    Widget Function(BuildContext context, Object? arguments);

class _RouteEntry {
  const _RouteEntry(this.builder, {required this.protected});
  final RouteBodyBuilder builder;
  final bool protected;
}

/// Shared named-route table with an authentication guard.
///
/// Every module registers its screens once at startup:
/// ```dart
/// AppRouter.register(AppRoutes.map, (ctx, args) => const MapScreen());
/// ```
/// Routes are protected by default: if a signed-out user opens one, they get
/// the Login screen instead and land on the requested route after logging
/// in. Pass `protected: false` only for public screens (login, register…).
abstract final class AppRouter {
  static final Map<String, _RouteEntry> _routes = {};

  static void register(
    String name,
    RouteBodyBuilder builder, {
    bool protected = true,
  }) {
    assert(!_routes.containsKey(name), 'Route $name registered twice');
    _routes[name] = _RouteEntry(builder, protected: protected);
  }

  static bool isRegistered(String name) => _routes.containsKey(name);

  /// Clears registrations (tests only).
  @visibleForTesting
  static void reset() => _routes.clear();

  /// Plug into `MaterialApp.onGenerateRoute`.
  static Route<dynamic>? onGenerateRoute(
    RouteSettings settings, {
    required AuthController auth,
    required String loginRoute,
  }) {
    final entry = _routes[settings.name];
    if (entry == null) return null;

    if (entry.protected && !auth.isSignedIn) {
      auth.rememberPendingRoute(
        PendingRoute(settings.name!, settings.arguments),
      );
      final login = _routes[loginRoute]!;
      return HcPageRoute(
        settings: RouteSettings(name: loginRoute),
        builder: (ctx) => login.builder(ctx, null),
      );
    }
    return HcPageRoute(
      settings: settings,
      builder: (ctx) => entry.builder(ctx, settings.arguments),
    );
  }
}
