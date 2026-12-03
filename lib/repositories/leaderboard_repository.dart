import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/supabase_error_mapper.dart';
import '../models/gamification/leaderboard_entry.dart';
import '../services/supabase_service.dart';

/// Data access contract for global & weekly explorer rankings (Member 5).
abstract interface class LeaderboardRepository {
  Future<List<LeaderboardEntry>> fetchLeaderboard({
    required LeaderboardPeriod period,
    required String currentUserId,
    int limit = 50,
  });
}

/// Calls the privacy-safe `public.get_leaderboard` RPC, which never exposes
/// email addresses or full names (matching Member 1's `get_public_profiles`).
class SupabaseLeaderboardRepository implements LeaderboardRepository {
  SupabaseLeaderboardRepository({SupabaseClient? client})
      : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  SupabaseClient get _db => _clientOverride ?? SupabaseService.instance.client;

  @override
  Future<List<LeaderboardEntry>> fetchLeaderboard({
    required LeaderboardPeriod period,
    required String currentUserId,
    int limit = 50,
  }) async {
    try {
      final rows = await _db
          .rpc(
            'get_leaderboard',
            params: {'p_period': period.dbValue, 'p_limit': limit},
          )
          .timeout(const Duration(seconds: 20));
      return [
        for (final r in (rows as List))
          LeaderboardEntry.fromMap(
            Map<String, dynamic>.from(r as Map),
            currentUserId: currentUserId,
          ),
      ];
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }
}

