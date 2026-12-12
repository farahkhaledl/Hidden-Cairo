import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/supabase_error_mapper.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

/// Access to `public.profiles` (one row per auth user).
///
/// RLS guarantees a user can only read/update their own row; the `.eq('id')`
/// filters are for correctness, not security.
abstract interface class ProfileRepository {
  Future<UserProfile> fetch(String userId, {required String email});
  Future<UserProfile> update(
    String userId,
    ProfileUpdate update, {
    required String email,
  });
  Future<void> setAvatarPath(String userId, String? path);
  Future<void> setReduceMotion(String userId, bool value);
  Future<bool> isUsernameAvailable(String username);
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository({SupabaseClient? client})
    : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  SupabaseClient get _db => _clientOverride ?? SupabaseService.instance.client;

  static const _table = 'profiles';
  static const _columns =
      'id, full_name, username, avatar_path, reduce_motion, created_at, updated_at';

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body().timeout(const Duration(seconds: 20));
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<UserProfile> fetch(String userId, {required String email}) =>
      _guard(() async {
        final row =
            await _db.from(_table).select(_columns).eq('id', userId).single();
        return UserProfile.fromMap(row, email: email);
      });

  @override
  Future<UserProfile> update(
    String userId,
    ProfileUpdate update, {
    required String email,
  }) => _guard(() async {
    final row =
        await _db
            .from(_table)
            .update(update.toMap())
            .eq('id', userId)
            .select(_columns)
            .single();
    return UserProfile.fromMap(row, email: email);
  });

  @override
  Future<void> setAvatarPath(String userId, String? path) => _guard(
    () => _db.from(_table).update({'avatar_path': path}).eq('id', userId),
  );

  @override
  Future<void> setReduceMotion(String userId, bool value) => _guard(
    () => _db.from(_table).update({'reduce_motion': value}).eq('id', userId),
  );

  @override
  Future<bool> isUsernameAvailable(String username) => _guard(() async {
    final res = await _db.rpc(
      'is_username_available',
      params: {'p_username': username},
    );
    return res == true;
  });
}
