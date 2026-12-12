import 'package:flutter/widgets.dart';

import '../core/theme/hc_motion.dart';
import '../models/user_profile.dart';
import 'auth_controller.dart';
import 'profile_controller.dart';

/// Makes the auth + profile controllers available to the whole widget tree
/// and rebuilds dependents when either changes.
///
/// Usage from ANY module:
/// ```dart
/// final uid = context.currentUserId;          // String? (null if signed out)
/// final profile = context.currentProfile;     // UserProfile? (name, avatar…)
/// final auth = context.auth;                  // AuthController (actions)
/// ```
/// Outside widgets (e.g. a repository), inject [AuthController] and call
/// `requireUserId()`.
class AuthScope extends InheritedNotifier<Listenable> {
  AuthScope({
    super.key,
    required this.auth,
    required this.profile,
    required Widget child,
  }) : super(
         notifier: Listenable.merge([auth, profile]),
         child: _MotionBridge(profile: profile, child: child),
       );

  final AuthController auth;
  final ProfileController profile;

  static AuthScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(
      scope != null,
      'AuthScope not found. Wrap the app in AuthScope (see app.dart).',
    );
    return scope!;
  }

  /// Non-listening lookup (for callbacks such as onPressed).
  static AuthScope read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AuthScope>()!;

  @override
  bool updateShouldNotify(AuthScope oldWidget) =>
      super.updateShouldNotify(oldWidget) ||
      auth != oldWidget.auth ||
      profile != oldWidget.profile;
}

/// Feeds the user's "Reduce motion" preference into [ReduceMotionScope].
class _MotionBridge extends StatelessWidget {
  const _MotionBridge({required this.profile, required this.child});
  final ProfileController profile;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: profile,
    builder:
        (context, child) =>
            ReduceMotionScope(reduce: profile.reduceMotion, child: child!),
    child: child,
  );
}

extension AuthContext on BuildContext {
  AuthController get auth => AuthScope.of(this).auth;
  ProfileController get profileController => AuthScope.of(this).profile;
  String? get currentUserId => AuthScope.of(this).auth.userId;
  UserProfile? get currentProfile => AuthScope.of(this).profile.profile;
}
