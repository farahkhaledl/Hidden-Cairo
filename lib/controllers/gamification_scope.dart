import 'package:flutter/widgets.dart';

import '../repositories/sandbox_gamification_store.dart';
import 'gamification_controller.dart';
import 'leaderboard_controller.dart';
import 'notification_controller.dart';

/// Makes Member 5's controllers (Gamification, Leaderboard, Notifications)
/// available to the entire widget tree and rebuilds dependents on changes.
///
/// Mirrors Member 1's `AuthScope`. Usage from ANY module:
/// ```dart
/// final gamification = context.gamification;
/// final unread = context.unreadNotificationCount;
/// await context.gamification.trackEvent(
///   GamificationEvent.questCompleted(questId: 'q1', questTitle: 'Citadel'),
/// );
/// ```
class GamificationScope extends InheritedNotifier<Listenable> {
  GamificationScope({
    super.key,
    required this.gamification,
    required this.leaderboard,
    required this.notifications,
    this.dataModeHolder,
    required super.child,
  }) : super(
          notifier: Listenable.merge([gamification, leaderboard, notifications]),
        );

  final GamificationController gamification;
  final LeaderboardController leaderboard;
  final NotificationController notifications;

  /// Optional holder exposed for `TestingHomeScreen` to toggle Live vs. Sandbox.
  final GamificationDataModeHolder? dataModeHolder;

  static GamificationScope of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<GamificationScope>();
    assert(
      scope != null,
      'GamificationScope not found. Wrap the app in GamificationScope (see app.dart).',
    );
    return scope!;
  }

  /// Non-listening lookup (safe inside callbacks like `onPressed`).
  static GamificationScope read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<GamificationScope>()!;

  /// Optional lookup (returns `null` in isolated Member 1 tests that omit GamificationScope).
  static GamificationScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GamificationScope>();

  /// Switches between Live Supabase and Local Sandbox (for `TestingHomeScreen`).
  Future<void> setDataMode(GamificationDataMode mode) async {
    final holder = dataModeHolder;
    if (holder == null || holder.mode == mode) return;
    holder.mode = mode;
    await refreshAll();
  }

  /// Resets the Local Sandbox data and reloads all controllers.
  Future<void> resetSandbox() async {
    final holder = dataModeHolder;
    if (holder == null) return;
    holder.sandbox.reset();
    await refreshAll();
  }

  /// Refreshes all three Member 5 controllers concurrently.
  Future<void> refreshAll() => Future.wait([
        gamification.load(),
        leaderboard.load(),
        notifications.load(),
      ]);

  @override
  bool updateShouldNotify(GamificationScope oldWidget) =>
      super.updateShouldNotify(oldWidget) ||
      gamification != oldWidget.gamification ||
      leaderboard != oldWidget.leaderboard ||
      notifications != oldWidget.notifications;
}

extension GamificationContext on BuildContext {
  GamificationController get gamification =>
      GamificationScope.of(this).gamification;
  LeaderboardController get leaderboard =>
      GamificationScope.of(this).leaderboard;
  NotificationController get notifications =>
      GamificationScope.of(this).notifications;
  int get unreadNotificationCount =>
      GamificationScope.maybeOf(this)?.notifications.unreadCount ?? 0;
}

