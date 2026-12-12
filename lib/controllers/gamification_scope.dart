import 'package:flutter/widgets.dart';

import '../repositories/sandbox_gamification_store.dart';
import 'gamification_controller.dart';
import 'leaderboard_controller.dart';
import 'notification_controller.dart';

/// Independent rebuild aspects for [GamificationScope].
///
/// Using an [InheritedModel] ensures that updating notifications only rebuilds
/// notification listeners (e.g. `NotificationBellButton`), without causing
/// spurious rebuilds in widgets that only read XP, levels, or leaderboards.
enum GamificationAspect { gamification, leaderboard, notifications }

/// Makes Member 5's controllers (Gamification, Leaderboard, Notifications)
/// available to the entire widget tree with aspect-scoped rebuilds.
///
/// Usage from ANY module:
/// ```dart
/// final gamification = context.gamification;
/// final unread = context.unreadNotificationCount;
/// await context.gamification.trackEvent(
///   GamificationEvent.questCompleted(questId: 'q1', questTitle: 'Citadel'),
/// );
/// ```
class GamificationScope extends StatefulWidget {
  const GamificationScope({
    super.key,
    required this.gamification,
    required this.leaderboard,
    required this.notifications,
    this.dataModeHolder,
    required this.child,
  });

  final GamificationController gamification;
  final LeaderboardController leaderboard;
  final NotificationController notifications;

  /// Optional holder exposed for `TestingHomeScreen` to toggle Live vs. Sandbox.
  final GamificationDataModeHolder? dataModeHolder;
  final Widget child;

  static GamificationScopeHandle of(
    BuildContext context, {
    GamificationAspect? aspect,
  }) {
    final model = InheritedModel.inheritFrom<_GamificationModel>(
      context,
      aspect: aspect,
    );
    assert(
      model != null,
      'GamificationScope not found. Wrap the app in GamificationScope (see app.dart).',
    );
    return model!.handle;
  }

  /// Non-listening lookup (safe inside callbacks like `onPressed`).
  static GamificationScopeHandle read(BuildContext context) {
    final model = context.getInheritedWidgetOfExactType<_GamificationModel>();
    assert(
      model != null,
      'GamificationScope not found. Wrap the app in GamificationScope (see app.dart).',
    );
    return model!.handle;
  }

  /// Optional listening lookup (returns `null` in isolated Member 1/2 tests
  /// that omit GamificationScope).
  static GamificationScopeHandle? maybeOf(
    BuildContext context, {
    GamificationAspect? aspect,
  }) =>
      InheritedModel.inheritFrom<_GamificationModel>(
        context,
        aspect: aspect,
      )?.handle;

  @override
  State<GamificationScope> createState() => _GamificationScopeState();
}

/// Facade exposed by [GamificationScope.of], [GamificationScope.read], and
/// [GamificationScope.maybeOf].
class GamificationScopeHandle {
  const GamificationScopeHandle({
    required this.gamification,
    required this.leaderboard,
    required this.notifications,
    this.dataModeHolder,
  });

  final GamificationController gamification;
  final LeaderboardController leaderboard;
  final NotificationController notifications;
  final GamificationDataModeHolder? dataModeHolder;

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
}

class _GamificationScopeState extends State<GamificationScope> {
  int _gamRev = 0;
  int _lbRev = 0;
  int _notifRev = 0;

  @override
  void initState() {
    super.initState();
    _attach(widget);
  }

  @override
  void didUpdateWidget(GamificationScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gamification != widget.gamification ||
        oldWidget.leaderboard != widget.leaderboard ||
        oldWidget.notifications != widget.notifications) {
      _detach(oldWidget);
      _attach(widget);
    }
  }

  void _attach(GamificationScope w) {
    w.gamification.addListener(_onGamification);
    w.leaderboard.addListener(_onLeaderboard);
    w.notifications.addListener(_onNotifications);
  }

  void _detach(GamificationScope w) {
    w.gamification.removeListener(_onGamification);
    w.leaderboard.removeListener(_onLeaderboard);
    w.notifications.removeListener(_onNotifications);
  }

  void _onGamification() {
    if (mounted) setState(() => _gamRev++);
  }

  void _onLeaderboard() {
    if (mounted) setState(() => _lbRev++);
  }

  void _onNotifications() {
    if (mounted) setState(() => _notifRev++);
  }

  @override
  void dispose() {
    _detach(widget);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _GamificationModel(
      handle: GamificationScopeHandle(
        gamification: widget.gamification,
        leaderboard: widget.leaderboard,
        notifications: widget.notifications,
        dataModeHolder: widget.dataModeHolder,
      ),
      gamRev: _gamRev,
      lbRev: _lbRev,
      notifRev: _notifRev,
      child: widget.child,
    );
  }
}

class _GamificationModel extends InheritedModel<GamificationAspect> {
  const _GamificationModel({
    required this.handle,
    required this.gamRev,
    required this.lbRev,
    required this.notifRev,
    required super.child,
  });

  final GamificationScopeHandle handle;
  final int gamRev;
  final int lbRev;
  final int notifRev;

  @override
  bool updateShouldNotify(_GamificationModel oldWidget) =>
      gamRev != oldWidget.gamRev ||
      lbRev != oldWidget.lbRev ||
      notifRev != oldWidget.notifRev ||
      handle.gamification != oldWidget.handle.gamification ||
      handle.leaderboard != oldWidget.handle.leaderboard ||
      handle.notifications != oldWidget.handle.notifications;

  @override
  bool updateShouldNotifyDependent(
    _GamificationModel oldWidget,
    Set<GamificationAspect> dependencies,
  ) {
    if (dependencies.contains(GamificationAspect.gamification) &&
        (gamRev != oldWidget.gamRev ||
            handle.gamification != oldWidget.handle.gamification)) {
      return true;
    }
    if (dependencies.contains(GamificationAspect.leaderboard) &&
        (lbRev != oldWidget.lbRev ||
            handle.leaderboard != oldWidget.handle.leaderboard)) {
      return true;
    }
    if (dependencies.contains(GamificationAspect.notifications) &&
        (notifRev != oldWidget.notifRev ||
            handle.notifications != oldWidget.handle.notifications)) {
      return true;
    }
    return false;
  }
}

extension GamificationContext on BuildContext {
  GamificationController get gamification =>
      GamificationScope.of(
        this,
        aspect: GamificationAspect.gamification,
      ).gamification;

  LeaderboardController get leaderboard =>
      GamificationScope.of(
        this,
        aspect: GamificationAspect.leaderboard,
      ).leaderboard;

  NotificationController get notifications =>
      GamificationScope.of(
        this,
        aspect: GamificationAspect.notifications,
      ).notifications;

  int get unreadNotificationCount =>
      GamificationScope.maybeOf(
        this,
        aspect: GamificationAspect.notifications,
      )?.notifications.unreadCount ??
      0;
}
