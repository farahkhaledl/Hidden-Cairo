import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/supabase_error_mapper.dart';
import '../models/gamification/app_notification.dart';
import '../services/supabase_service.dart';

/// Data access contract for in-app notifications (Member 5).
abstract interface class NotificationRepository {
  Future<List<AppNotification>> fetchNotifications(
    String userId, {
    int limit = 50,
  });

  Future<AppNotification> createNotification(
    String userId, {
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic> payload = const {},
  });

  Future<void> markAsRead(String userId, String notificationId);
  Future<void> markAllAsRead(String userId);
  Future<void> deleteNotification(String userId, String notificationId);
}

/// Supabase-backed implementation of [NotificationRepository].
class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository({SupabaseClient? client})
      : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  SupabaseClient get _db => _clientOverride ?? SupabaseService.instance.client;

  static const _table = 'notifications';
  static const _columns =
      'id, user_id, type, title, body, payload, is_read, created_at';

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body().timeout(const Duration(seconds: 20));
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<List<AppNotification>> fetchNotifications(
    String userId, {
    int limit = 50,
  }) =>
      _guard(() async {
        final rows = await _db
            .from(_table)
            .select(_columns)
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(limit);
        return [
          for (final r in (rows as List))
            AppNotification.fromMap(Map<String, dynamic>.from(r as Map)),
        ];
      });

  @override
  Future<AppNotification> createNotification(
    String userId, {
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic> payload = const {},
  }) =>
      _guard(() async {
        final row = await _db.rpc(
          'create_notification',
          params: {
            'p_type': type.dbValue,
            'p_title': title,
            'p_body': body,
            'p_payload': payload,
          },
        );
        return AppNotification.fromMap(Map<String, dynamic>.from(row as Map));
      });

  @override
  Future<void> markAsRead(String userId, String notificationId) => _guard(
        () => _db
            .from(_table)
            .update({'is_read': true})
            .eq('id', notificationId)
            .eq('user_id', userId),
      );

  @override
  Future<void> markAllAsRead(String userId) => _guard(
        () => _db
            .from(_table)
            .update({'is_read': true})
            .eq('user_id', userId)
            .eq('is_read', false),
      );

  @override
  Future<void> deleteNotification(String userId, String notificationId) =>
      _guard(
        () => _db
            .from(_table)
            .delete()
            .eq('id', notificationId)
            .eq('user_id', userId),
      );
}

