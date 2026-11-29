import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/core/errors/app_exception.dart';
import 'package:hidden_cairo/core/utils/image_validator.dart';
import 'package:hidden_cairo/models/user_profile.dart';

import '../helpers/fakes.dart';

void main() {
  group('UserProfile.fromMap', () {
    test('parses a full row', () {
      final p = UserProfile.fromMap({
        'id': testUserId,
        'full_name': '  Malak Hassan ',
        'username': 'malak_explorer',
        'avatar_path': '$testUserId/1700000000000.jpg',
        'reduce_motion': true,
        'created_at': '2026-03-14T10:00:00Z',
      }, email: testEmail);
      expect(p.fullName, 'Malak Hassan');
      expect(p.username, 'malak_explorer');
      expect(p.hasAvatar, isTrue);
      expect(p.reduceMotion, isTrue);
      expect(p.createdAt!.toUtc(), DateTime.utc(2026, 3, 14, 10));
      expect(p.email, testEmail);
    });

    test('treats blanks/missing as null and tolerates bad types', () {
      final p = UserProfile.fromMap(
          {'id': testUserId, 'full_name': '', 'username': 42, 'created_at': 'nope'},
          email: testEmail);
      expect(p.fullName, isNull);
      expect(p.username, isNull);
      expect(p.createdAt, isNull);
      expect(p.reduceMotion, isFalse);
    });

    test('throws on missing id', () {
      expect(() => UserProfile.fromMap({}, email: testEmail), throwsFormatException);
    });
  });

  group('display helpers', () {
    UserProfile p({String? name, String? username, String email = 'nour@example.com'}) =>
        UserProfile(id: testUserId, email: email, fullName: name, username: username);

    test('displayName falls back name → @username → email local part', () {
      expect(p(name: 'Nour Adel').displayName, 'Nour Adel');
      expect(p(username: 'nour').displayName, '@nour');
      expect(p().displayName, 'nour');
    });

    test('initials', () {
      expect(p(name: 'Nour Adel Salem').initials, 'NS');
      expect(p(name: 'Nour').initials, 'N');
      expect(p(name: 'ميريام همام').initials, 'مه');
      expect(p(username: 'zed').initials, 'Z');
    });

    test('copyWith clears avatar', () {
      final withAvatar = p().copyWith(avatarPath: 'x/1.jpg', avatarUrl: 'https://u');
      final cleared = withAvatar.copyWith(clearAvatar: true);
      expect(cleared.avatarPath, isNull);
      expect(cleared.avatarUrl, isNull);
    });
  });

  group('ProfileUpdate', () {
    test('normalises and whitelists columns', () {
      final u = ProfileUpdate(fullName: '  Malak   Hassan ', username: ' Malak_X ');
      expect(u.fullName, 'Malak Hassan');
      expect(u.username, 'malak_x');
      expect(u.toMap().keys, unorderedEquals(['full_name', 'username']));
    });
    test('empty username becomes null', () {
      expect(ProfileUpdate(fullName: 'A B', username: '  ').username, isNull);
    });
    test('differsFrom', () {
      const base = UserProfile(id: testUserId, email: testEmail, fullName: 'A B', username: 'ab_c');
      expect(ProfileUpdate(fullName: 'A B', username: 'ab_c').differsFrom(base), isFalse);
      expect(ProfileUpdate(fullName: 'A  B ', username: 'ab_c').differsFrom(base), isFalse);
      expect(ProfileUpdate(fullName: 'A C', username: 'ab_c').differsFrom(base), isTrue);
      expect(ProfileUpdate(fullName: 'A B', username: '').differsFrom(base), isTrue);
    });
  });

  group('AvatarImageValidator (content sniffing)', () {
    test('detects JPEG, PNG and WebP by magic bytes', () {
      expect(AvatarImageValidator.validate(fakeJpeg()), AvatarImageType.jpeg);
      expect(AvatarImageValidator.validate(fakePng()), AvatarImageType.png);
      final webp = Uint8List(512)
        ..setAll(0, 'RIFF'.codeUnits)
        ..setAll(8, 'WEBP'.codeUnits);
      expect(AvatarImageValidator.validate(webp), AvatarImageType.webp);
    });

    test('rejects disguised files (e.g. SVG/HTML renamed .jpg)', () {
      final svg = Uint8List.fromList('<svg onload="alert(1)">${' ' * 100}</svg>'.codeUnits);
      expect(
        () => AvatarImageValidator.validate(svg),
        throwsA(isA<AuthFailure>().having((f) => f.kind, 'kind', AuthFailureKind.invalidImage)),
      );
    });

    test('rejects files over 2 MB and tiny files', () {
      expect(
        () => AvatarImageValidator.validate(fakePng(size: AvatarImageValidator.maxBytes + 1)),
        throwsA(isA<AuthFailure>().having((f) => f.kind, 'kind', AuthFailureKind.imageTooLarge)),
      );
      expect(() => AvatarImageValidator.validate(fakePng(size: 16)), throwsA(isA<AuthFailure>()));
    });
  });

  test('AuthFailure messages are user-safe for every kind', () {
    for (final k in AuthFailureKind.values) {
      final m = AuthFailure(k).message;
      expect(m, isNotEmpty);
      expect(m.toLowerCase(), isNot(contains('exception')));
      expect(m.toLowerCase(), isNot(contains('postgres')));
    }
  });
}
