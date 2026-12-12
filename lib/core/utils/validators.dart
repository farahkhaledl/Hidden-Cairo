/// Pure input validation for the auth/profile forms.
///
/// Client-side only, for fast feedback. The same rules are enforced again in
/// Postgres (CHECK constraints in the migration) and by Supabase Auth, so
/// nothing here is trusted for security.
///
/// Every function returns `null` when valid, or a user-facing message.
abstract final class Validators {
  static const int passwordMin = 8;

  /// Supabase Auth hashes with bcrypt, which ignores bytes past 72.
  static const int passwordMax = 72;
  static const int nameMin = 2;
  static const int nameMax = 60;
  static const int usernameMin = 3;
  static const int usernameMax = 20;

  static final RegExp _email = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$",
  );

  // Letters/marks in any script (Arabic names included), spaces, . ' -
  static final RegExp _name = RegExp(
    r"^[\p{L}\p{M}][\p{L}\p{M} .'\-]*$",
    unicode: true,
  );

  /// Must match the CHECK constraint on public.profiles.username.
  static final RegExp username = RegExp(r'^[a-z][a-z0-9_]{2,19}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email address.';
    if (v.length > 254 || !_email.hasMatch(v)) {
      return 'Enter a valid email address, like name@example.com.';
    }
    return null;
  }

  /// Login only checks presence: never reveal password rules on sign-in.
  static String? loginPassword(String? value) =>
      (value == null || value.isEmpty) ? 'Enter your password.' : null;

  /// Rules for creating or changing a password.
  static String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Create a password.';
    if (v.length < passwordMin) {
      return 'Use at least $passwordMin characters.';
    }
    if (v.length > passwordMax) {
      return 'Use at most $passwordMax characters.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'Include at least one letter and one number.';
    }
    if (v.trim() != v) return 'Remove spaces at the start or end.';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Re-enter your password.';
    if (value != original) return 'Passwords don’t match.';
    return null;
  }

  static String? fullName(String? value) {
    final v = collapseSpaces(value ?? '');
    if (v.isEmpty) return 'Enter your name.';
    if (v.length < nameMin) return 'Name is too short.';
    if (v.length > nameMax) return 'Use at most $nameMax characters.';
    if (!_name.hasMatch(v)) {
      return 'Use letters, spaces, apostrophes, dots or hyphens only.';
    }
    return null;
  }

  /// Username is optional; empty means "not set".
  static String? optionalUsername(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null;
    if (v.length < usernameMin || v.length > usernameMax) {
      return 'Use $usernameMin–$usernameMax characters.';
    }
    if (!username.hasMatch(v)) {
      return 'Start with a letter; use lowercase letters, numbers and _ only.';
    }
    return null;
  }

  static String collapseSpaces(String v) =>
      v.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Normalises an email for submission (trim + lowercase).
  static String normaliseEmail(String v) => v.trim().toLowerCase();
}
