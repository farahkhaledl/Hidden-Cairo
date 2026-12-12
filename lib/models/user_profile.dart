import '../core/utils/validators.dart';

/// Identity of the signed-in Supabase user (from Auth, not the profiles table).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.createdAt,
    this.emailConfirmed = false,
    this.pendingEmail,
  });

  final String id;
  final String email;
  final DateTime? createdAt;
  final bool emailConfirmed;

  /// Set while an email change is waiting for confirmation.
  final String? pendingEmail;
}

/// Row of `public.profiles`, joined with the auth email for display.
///
/// Email is deliberately NOT stored in profiles: Supabase Auth owns it, so it
/// can't drift out of sync or be changed without verification.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    this.fullName,
    this.username,
    this.avatarPath,
    this.avatarUrl,
    this.createdAt,
    this.updatedAt,
    this.reduceMotion = false,
  });

  final String id;
  final String email;
  final String? fullName;
  final String? username;

  /// Object path inside the private `avatars` bucket, e.g. `<uid>/169….jpg`.
  final String? avatarPath;

  /// Short-lived signed URL for [avatarPath]; never persisted.
  final String? avatarUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool reduceMotion;

  /// Best name to show: full name → @username → email local part.
  String get displayName {
    final n = fullName?.trim();
    if (n != null && n.isNotEmpty) return n;
    if (username != null && username!.isNotEmpty) return '@$username';
    final at = email.indexOf('@');
    return at > 0 ? email.substring(0, at) : 'Explorer';
  }

  String get initials {
    final n = fullName?.trim() ?? '';
    final parts = n.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) {
      final src = (username?.isNotEmpty ?? false) ? username! : email;
      return src.isEmpty
          ? ''
          : String.fromCharCode(src.runes.first).toUpperCase();
    }
    final first = String.fromCharCode(parts.first.runes.first);
    final last =
        parts.length > 1 ? String.fromCharCode(parts.last.runes.first) : '';
    return (first + last).toUpperCase();
  }

  bool get hasAvatar => avatarPath != null && avatarPath!.isNotEmpty;

  factory UserProfile.fromMap(
    Map<String, dynamic> map, {
    required String email,
  }) {
    DateTime? parse(Object? v) =>
        v is String ? DateTime.tryParse(v)?.toLocal() : null;
    String? str(Object? v) {
      if (v is! String) return null;
      final t = v.trim();
      return t.isEmpty ? null : t;
    }

    final id = map['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('profile row is missing id');
    }
    return UserProfile(
      id: id,
      email: email,
      fullName: str(map['full_name']),
      username: str(map['username']),
      avatarPath: str(map['avatar_path']),
      createdAt: parse(map['created_at']),
      updatedAt: parse(map['updated_at']),
      reduceMotion: map['reduce_motion'] == true,
    );
  }

  UserProfile copyWith({
    String? email,
    String? fullName,
    String? username,
    bool clearUsername = false,
    String? avatarPath,
    bool clearAvatar = false,
    String? avatarUrl,
    DateTime? updatedAt,
    bool? reduceMotion,
  }) => UserProfile(
    id: id,
    email: email ?? this.email,
    fullName: fullName ?? this.fullName,
    username: clearUsername ? null : (username ?? this.username),
    avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
    avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    reduceMotion: reduceMotion ?? this.reduceMotion,
  );
}

/// The editable subset of a profile, normalised for saving.
class ProfileUpdate {
  ProfileUpdate({required String fullName, String? username})
    : fullName = Validators.collapseSpaces(fullName),
      username =
          (username == null || username.trim().isEmpty)
              ? null
              : username.trim().toLowerCase();

  final String fullName;
  final String? username;

  /// Only whitelisted columns: id/created_at/avatar_path are never sent here.
  Map<String, dynamic> toMap() => {'full_name': fullName, 'username': username};

  bool differsFrom(UserProfile p) =>
      fullName != (p.fullName ?? '') || username != p.username;
}
