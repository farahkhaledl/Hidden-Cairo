/// Heuristic password strength used for the live meter on Register and
/// Change Password. Guidance only: the hard rule is [newPassword]
/// plus whatever minimum is configured in Supabase Auth.
enum PasswordStrength {
  empty(0, ''),
  weak(1, 'Weak'),
  fair(2, 'Fair'),
  good(3, 'Good'),
  strong(4, 'Strong');

  const PasswordStrength(this.level, this.label);
  final int level;
  final String label;

  static const _common = {
    'password',
    'password1',
    'password123',
    '12345678',
    '123456789',
    'qwerty123',
    'iloveyou',
    'abc12345',
    'letmein1',
    'welcome1',
    'admin123',
    'cairo123',
    'egypt123',
    'hiddencairo',
    '11111111',
  };

  static PasswordStrength evaluate(String pw) {
    if (pw.isEmpty) return PasswordStrength.empty;
    final lower = pw.toLowerCase();
    if (_common.contains(lower) || pw.length < 8) return PasswordStrength.weak;

    var score = 0;
    if (pw.length >= 8) score++;
    if (pw.length >= 12) score++;
    if (pw.length >= 16) score++;

    final classes =
        [
          RegExp(r'[a-z]'),
          RegExp(r'[A-Z]'),
          RegExp(r'\d'),
          RegExp(r'[^A-Za-z0-9]'),
        ].where((r) => r.hasMatch(pw)).length;
    score += classes - 1; // 0..3

    // Penalise runs like "aaaa" and single-character-class passwords.
    if (RegExp(r'(.)\1{3,}').hasMatch(pw)) score -= 2;
    if (classes == 1) score -= 1;

    if (score <= 1) return PasswordStrength.weak;
    if (score == 2) return PasswordStrength.fair;
    if (score <= 4) return PasswordStrength.good;
    return PasswordStrength.strong;
  }
}
