import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../models/gamification/app_notification.dart';
import '../repositories/notification_repository.dart';
import 'auth_controller.dart';

/// Owns the signed-in user's in-app notifications and unread badge count (Member 5).
class NotificationController extends ChangeNotifier {
  NotificationController({
    required AuthController auth,
    required NotificationRepository repository,
  })  : _auth = auth,
        _repo = repository {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthController _auth;
  final NotificationRepository _repo;

  List<AppNotification> _notifications = const [];
  bool _loading = false;
  AppException? _loadError;
  String? _loadedFor;

  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _loading;
  AppException? get loadError => _loadError;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  bool get hasUnread => unreadCount > 0;

  List<AppNotification> get unreadNotifications =>
      _notifications.where((n) => !n.isRead).toList();

  List<AppNotification> get readNotifications =>
      _notifications.where((n) => n.isRead).toList();

  void _onAuthChanged() {
    final user = _auth.isSignedIn ? _auth.user : null;
    if (user == null) {
      if (_notifications.isNotEmpty || _loadedFor != null) {
        _notifications = const [];
        _loadedFor = null;
        _loadError = null;
        notifyListeners();
      }
      return;
    }
    if (_loadedFor != user.id) {
      _loadedFor = user.id;
      unawaited(load());
    }
  }

  Future<void> load() async {
    final uid = _auth.userId;
    if (uid == null) return;
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      final list = await _repo.fetchNotifications(uid);
      if (_auth.userId == uid) _notifications = list;
    } on AppException catch (e) {
      _loadError = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> pushNotification({
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic> payload = const {},
  }) async {
    final uid = _auth.userId;
    if (uid == null) {
      throw GamificationFailure(GamificationFailureKind.unauthenticated);
    }
    final created = await _repo.createNotification(
      uid,
      type: type,
      title: title,
      body: body,
      payload: payload,
    );
    _notifications = [created, ..._notifications];
    notifyListeners();
  }

  Future<void> markAsRead(String notificationId) async {
    final uid = _auth.userId;
    if (uid == null) return;
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx == -1 || _notifications[idx].isRead) return;

    final previous = _notifications;
    _notifications = [
      for (final n in _notifications)
        n.id == notificationId ? n.copyWith(isRead: true) : n,
    ];
    notifyListeners();
    try {
      await _repo.markAsRead(uid, notificationId);
    } catch (_) {
      _notifications = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> markAllAsRead() async {
    final uid = _auth.userId;
    if (uid == null || !hasUnread) return;
    final previous = _notifications;
    _notifications = [for (final n in _notifications) n.copyWith(isRead: true)];
    notifyListeners();
    try {
      await _repo.markAllAsRead(uid);
    } catch (_) {
      _notifications = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> dismiss(String notificationId) async {
    final uid = _auth.userId;
    if (uid == null) return;
    final previous = _notifications;
    _notifications =
        _notifications.where((n) => n.id != notificationId).toList();
    notifyListeners();
    try {
      await _repo.deleteNotification(uid, notificationId);
    } catch (_) {
      _notifications = previous;
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}

