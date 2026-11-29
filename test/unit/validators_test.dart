import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/config/supabase_config.dart';
import 'package:hidden_cairo/core/utils/password_strength.dart';
import 'package:hidden_cairo/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('accepts valid addresses (trimmed)', () {
      expect(Validators.email('name@example.com'), isNull);
      expect(Validators.email('  first.last+tag@sub.example.co  '), isNull);
    });
    test('rejects empty and malformed', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
      for (final bad in ['plain', 'a@b', '@example.com', 'a@.com', 'a b@example.com', 'a@exa mple.com']) {
        expect(Validators.email(bad), isNotNull, reason: bad);
      }
    });
    test('rejects > 254 chars', () {
      expect(Validators.email('${'a' * 250}@x.com'), isNotNull);
    });
  });

  group('Validators.newPassword', () {
    test('requires 8+ chars, a letter and a number', () {
      expect(Validators.newPassword('Sphinx2026'), isNull);
      expect(Validators.newPassword(''), isNotNull);
      expect(Validators.newPassword('Ab1'), contains('8'));
      expect(Validators.newPassword('abcdefgh'), contains('number'));
      expect(Validators.newPassword('12345678'), contains('letter'));
    });
    test('enforces bcrypt 72-char ceiling', () {
      expect(Validators.newPassword('a1${'x' * 71}'), isNotNull);
      expect(Validators.newPassword('a1${'x' * 70}'), isNull);
    });
    test('rejects leading/trailing spaces', () {
      expect(Validators.newPassword(' Sphinx2026'), isNotNull);
    });
  });

  test('login password only checks presence (no rule leakage)', () {
    expect(Validators.loginPassword('x'), isNull);
    expect(Validators.loginPassword(''), isNotNull);
  });

  test('confirmPassword must match', () {
    expect(Validators.confirmPassword('abc', 'abc'), isNull);
    expect(Validators.confirmPassword('abd', 'abc'), isNotNull);
    expect(Validators.confirmPassword('', 'abc'), isNotNull);
  });

  group('Validators.fullName', () {
    test('accepts Latin and Arabic names with punctuation', () {
      expect(Validators.fullName('Malak Hassan'), isNull);
      expect(Validators.fullName("O'Brien-Smith Jr."), isNull);
      expect(Validators.fullName('ميريام همام'), isNull);
    });
    test('rejects short, long, digits and symbols', () {
      expect(Validators.fullName('A'), isNotNull);
      expect(Validators.fullName('A' * 61), isNotNull);
      expect(Validators.fullName('R2D2'), isNotNull);
      expect(Validators.fullName('<script>'), isNotNull);
      expect(Validators.fullName('   '), isNotNull);
    });
  });

  group('Validators.optionalUsername (mirrors SQL CHECK)', () {
    test('empty is allowed', () => expect(Validators.optionalUsername(''), isNull));
    test('valid', () {
      expect(Validators.optionalUsername('malak_explorer'), isNull);
      expect(Validators.optionalUsername('abc'), isNull);
    });
    test('invalid', () {
      for (final bad in ['ab', '1abc', 'Malak', 'has space', 'émile', 'a' * 21, 'bad-dash']) {
        expect(Validators.optionalUsername(bad), isNotNull, reason: bad);
      }
    });
  });

  test('normalisers', () {
    expect(Validators.normaliseEmail('  Name@Example.COM '), 'name@example.com');
    expect(Validators.collapseSpaces('  Malak    Hassan  '), 'Malak Hassan');
  });

  group('PasswordStrength', () {
    test('levels are ordered sensibly', () {
      expect(PasswordStrength.evaluate(''), PasswordStrength.empty);
      expect(PasswordStrength.evaluate('abc'), PasswordStrength.weak);
      expect(PasswordStrength.evaluate('password123'), PasswordStrength.weak);
      expect(PasswordStrength.evaluate('aaaaaaaa1'), PasswordStrength.weak);
      expect(PasswordStrength.evaluate('sphinx2026').level, greaterThanOrEqualTo(2));
      expect(PasswordStrength.evaluate('Sphinx-Of-Giza#2026'), PasswordStrength.strong);
    });
  });

  group('SupabaseConfig.isSecretKey', () {
    // header.payload.signature with payload {"role":"service_role"} / {"role":"anon"}
    const serviceJwt = 'eyJhbGciOiJIUzI1NiJ9.eyJyb2xlIjoic2VydmljZV9yb2xlIn0.sig';
    const anonJwt = 'eyJhbGciOiJIUzI1NiJ9.eyJyb2xlIjoiYW5vbiJ9.sig';
    test('detects service-role and secret keys', () {
      expect(SupabaseConfig.isSecretKey(serviceJwt), isTrue);
      expect(SupabaseConfig.isSecretKey('sb_secret_abc'), isTrue);
    });
    test('allows anon / publishable keys', () {
      expect(SupabaseConfig.isSecretKey(anonJwt), isFalse);
      expect(SupabaseConfig.isSecretKey('sb_publishable_abc'), isFalse);
      expect(SupabaseConfig.isSecretKey('garbage'), isFalse);
    });
  });
}
