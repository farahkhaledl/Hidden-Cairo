/// Time window for explorer leaderboard rankings.
enum LeaderboardPeriod {
  weekly('weekly', 'This Week'),
  allTime('all_time', 'All Time');

  const LeaderboardPeriod(this.dbValue, this.label);

  final String dbValue;
  final String label;
}

/// Single ranked explorer row returned by `public.get_leaderboard`.
///
/// Privacy rule (matching Member 1's `get_public_profiles`): never includes
/// email or full name — only `@username` (or `'Explorer'`) and `avatarPath`.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.xp,
    required this.level,
    this.avatarPath,
    this.avatarUrl,
    this.pinnedBadgeCode,
    this.isCurrentUser = false,
  });

  final int rank;
  final String userId;
  final String displayName;
  final String? avatarPath;

  /// Resolved signed URL from `AvatarStorageService` (never persisted).
  final String? avatarUrl;
  final int xp;
  final int level;
  final String? pinnedBadgeCode;
  final bool isCurrentUser;

  String get initials {
    final clean = displayName.replaceFirst(RegExp(r'^@+'), '').trim();
    if (clean.isEmpty) return 'E';
    return String.fromCharCode(clean.runes.first).toUpperCase();
  }

  factory LeaderboardEntry.fromMap(
    Map<String, dynamic> map, {
    String? currentUserId,
  }) {
    final userId = map['user_id'];
    if (userId is! String || userId.isEmpty) {
      throw const FormatException('leaderboard row is missing user_id');
    }
    return LeaderboardEntry(
      rank: (map['rank'] as num?)?.toInt() ?? 0,
      userId: userId,
      displayName: (map['display_name'] as String?)?.trim().isNotEmpty == true
          ? (map['display_name'] as String).trim()
          : 'Explorer',
      avatarPath: (map['avatar_path'] as String?)?.trim().isNotEmpty == true
          ? (map['avatar_path'] as String).trim()
          : null,
      xp: (map['xp'] as num?)?.toInt() ?? 0,
      level: (map['level'] as num?)?.toInt() ?? 1,
      pinnedBadgeCode: map['pinned_badge_code'] as String?,
      isCurrentUser: currentUserId != null && userId == currentUserId,
    );
  }

  LeaderboardEntry copyWith({
    int? rank,
    String? avatarUrl,
    int? xp,
    int? level,
    bool? isCurrentUser,
  }) =>
      LeaderboardEntry(
        rank: rank ?? this.rank,
        userId: userId,
        displayName: displayName,
        avatarPath: avatarPath,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        xp: xp ?? this.xp,
        level: level ?? this.level,
        pinnedBadgeCode: pinnedBadgeCode,
        isCurrentUser: isCurrentUser ?? this.isCurrentUser,
      );
}

