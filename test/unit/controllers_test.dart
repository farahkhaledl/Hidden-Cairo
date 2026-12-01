import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/controllers/auth_controller.dart';
import 'package:hidden_cairo/controllers/profile_controller.dart';
import 'package:hidden_cairo/core/errors/app_exception.dart';
import 'package:hidden_cairo/models/auth_event.dart';
import 'package:hidden_cairo/models/user_profile.dart';

import '../helpers/fakes.dart';

void main() {
  group('AuthController', () {
    late FakeAuthService service;
    late AuthController auth;

    setUp(() {
      service = FakeAuthService();
      auth = AuthController(service)..start();
    });
    tearDown(() => auth.dispose());

    test('starts signed out without a persisted session', () {
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.userId, isNull);
      expect(() => auth.requireUserId(), throwsA(isA<AuthFailure>()));
    });

    test('restores a persisted session on start', () {
      final restored = AuthController(FakeAuthService(signedInAs: testUser()))..start();
      expect(restored.status, AuthStatus.signedIn);
      expect(restored.requireUserId(), testUserId);
      restored.dispose();
    });

    test('signIn normalises email and updates state', () async {
      await auth.signIn('  Malak@Example.com ', testPassword);
      expect(auth.isSignedIn, isTrue);
      expect(auth.user!.email, 'malak@example.com');
    });

    test('wrong password surfaces invalidCredentials and stays signed out', () async {
      await expectLater(
        auth.signIn(testEmail, 'nope'),
        throwsA(isA<AuthFailure>().having((f) => f.kind, 'kind', AuthFailureKind.invalidCredentials)),
      );
      expect(auth.status, AuthStatus.signedOut);
    });

    test('concurrent sign-in taps send only ONE request', () async {
      service.gate = Completer<void>();
      final a = auth.signIn(testEmail, testPassword);
      final b = auth.signIn(testEmail, testPassword);
      expect(auth.isBusy('signIn'), isTrue);
      service.gate!.complete();
      await Future.wait([a, b]);
      expect(service.signInCalls, 1);
    });

    test('sign-up with email confirmation stays signed out', () async {
      service.requireEmailConfirmation = true;
      final r = await auth.signUp(fullName: 'Malak Hassan', email: testEmail, password: testPassword);
      expect(r.needsEmailConfirmation, isTrue);
      expect(auth.isSignedIn, isFalse);
    });

    test('sign-up without confirmation signs in', () async {
      await auth.signUp(fullName: 'Malak Hassan', email: testEmail, password: testPassword);
      expect(auth.isSignedIn, isTrue);
    });

    test('password recovery event → recovery status → completes to signedIn', () async {
      service.emit(AuthEventType.passwordRecovery, testUser());
      await pumpEventQueue();
      expect(auth.status, AuthStatus.passwordRecovery);

      // A token refresh during recovery must NOT skip the reset screen.
      service.emit(AuthEventType.tokenRefreshed, testUser());
      await pumpEventQueue();
      expect(auth.status, AuthStatus.passwordRecovery);

      await auth.completePasswordReset('NewSphinx2027');
      expect(service.lastPasswordSet, 'NewSphinx2027');
      expect(auth.status, AuthStatus.signedIn);
    });

    test('server-side sign-out (expired/revoked session) → signedOut', () async {
      await auth.signIn(testEmail, testPassword);
      service.emit(AuthEventType.signedOut);
      await pumpEventQueue();
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.userId, isNull);
    });

    test('auth stream error (e.g. expired link) keeps a valid session signed in', () async {
      await auth.signIn(testEmail, testPassword);
      service.emitError(AuthFailure(AuthFailureKind.sessionExpired));
      await pumpEventQueue();
      expect(auth.status, AuthStatus.signedIn);

      // Without a session the same error signs the app out.
      await service.signOut();
      service.emitError(AuthFailure(AuthFailureKind.sessionExpired));
      await pumpEventQueue();
      expect(auth.status, AuthStatus.signedOut);
    });

    test('changePassword verifies the current password first', () async {
      await auth.signIn(testEmail, testPassword);
      await expectLater(
        auth.changePassword(current: 'wrong', next: 'NewSphinx2027'),
        throwsA(isA<AuthFailure>()),
      );
      expect(service.lastPasswordSet, isNull);
      await expectLater(
        auth.changePassword(current: testPassword, next: testPassword),
        throwsA(isA<AuthFailure>().having((f) => f.kind, 'kind', AuthFailureKind.samePassword)),
      );
      await auth.changePassword(current: testPassword, next: 'NewSphinx2027');
      expect(service.lastPasswordSet, 'NewSphinx2027');
    });

    test('deleteAccount: wrong password never deletes; right password cleans up then deletes', () async {
      await auth.signIn(testEmail, testPassword);
      var cleaned = false;
      await expectLater(auth.deleteAccount('wrong', cleanup: () async => cleaned = true),
          throwsA(isA<AuthFailure>()));
      expect(service.deleteCalls, 0);
      expect(cleaned, isFalse);

      final result = await auth.deleteAccount(testPassword, cleanup: () async => cleaned = true);
      expect(cleaned, isTrue);
      expect(result.filesRemoved, isTrue);
      expect(service.deleteCalls, 1);
      expect(auth.status, AuthStatus.signedOut);
    });

    test('deleteAccount: failed file cleanup is reported, account still deleted', () async {
      await auth.signIn(testEmail, testPassword);
      final result = await auth.deleteAccount(
        testPassword,
        cleanup: () async => throw AuthFailure(AuthFailureKind.network),
      );
      expect(result.filesRemoved, isFalse);
      expect(service.deleteCalls, 1);
      expect(auth.status, AuthStatus.signedOut);
    });

    test('deleteAccount: if the delete RPC fails the user stays signed in', () async {
      await auth.signIn(testEmail, testPassword);
      service.failDeleteWith = AuthFailure(AuthFailureKind.network);
      await expectLater(auth.deleteAccount(testPassword), throwsA(isA<AuthFailure>()));
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.userId, testUserId);
    });

    test('completePasswordReset is rejected outside a recovery session', () async {
      // Signed out: e.g. /reset-password opened directly.
      await expectLater(auth.completePasswordReset('NewSphinx2027'),
          throwsA(isA<AuthFailure>().having((f) => f.kind, 'kind', AuthFailureKind.sessionExpired)));
      expect(service.lastPasswordSet, isNull);

      // Normal signed-in session: must use changePassword instead.
      await auth.signIn(testEmail, testPassword);
      await expectLater(auth.completePasswordReset('NewSphinx2027'), throwsA(isA<AuthFailure>()));
      expect(service.lastPasswordSet, isNull);
      expect(auth.status, AuthStatus.signedIn);
    });

    test('pending route is handed over once', () {
      auth.rememberPendingRoute(const PendingRoute('/settings'));
      expect(auth.takePendingRoute()!.name, '/settings');
      expect(auth.takePendingRoute(), isNull);
    });
  });

  group('ProfileController', () {
    late FakeAuthService service;
    late AuthController auth;
    late FakeProfileRepository repo;
    late FakeAvatarStorage storage;
    late ProfileController pc;

    setUp(() async {
      service = FakeAuthService(signedInAs: testUser());
      auth = AuthController(service)..start();
      repo = FakeProfileRepository();
      storage = FakeAvatarStorage();
      pc = ProfileController(auth: auth, repository: repo, storage: storage);
      await pumpEventQueue();
    });
    tearDown(() {
      pc.dispose();
      auth.dispose();
    });

    test('loads the profile for the signed-in user', () {
      expect(pc.profile!.fullName, 'Malak Hassan');
      expect(pc.profile!.email, testEmail);
      expect(repo.fetchCalls, 1);
    });

    test('clears on logout and reloads on next login', () async {
      await auth.signOut();
      expect(pc.profile, isNull);
      await auth.signIn(testEmail, testPassword);
      await pumpEventQueue();
      expect(pc.profile, isNotNull);
      expect(repo.fetchCalls, 2);
    });

    test('load failure is exposed, not thrown', () async {
      repo.failNext = AuthFailure(AuthFailureKind.network);
      await pc.load();
      expect(pc.loadError!.kind, AuthFailureKind.network);
    });

    test('save persists changes; no-op when nothing changed', () async {
      await pc.save(ProfileUpdate(fullName: 'Malak Hassan', username: 'malak_explorer'));
      expect(repo.updateCalls, 0);
      await pc.save(ProfileUpdate(fullName: 'Malak H. Hassan', username: 'malak_h'));
      expect(repo.updateCalls, 1);
      expect(pc.profile!.fullName, 'Malak H. Hassan');
      expect(pc.profile!.username, 'malak_h');
    });

    test('taken username raises usernameTaken and keeps old data', () async {
      await expectLater(
        pc.save(ProfileUpdate(fullName: 'Malak Hassan', username: 'taken_name')),
        throwsA(isA<AuthFailure>().having((f) => f.kind, 'kind', AuthFailureKind.usernameTaken)),
      );
      expect(pc.profile!.username, 'malak_explorer');
    });

    test('uploadAvatar stores in own folder, updates profile, deletes previous file', () async {
      await pc.uploadAvatar(fakePng());
      final first = pc.profile!.avatarPath!;
      expect(first, startsWith('$testUserId/'));
      expect(storage.objects.containsKey(first), isTrue);

      await pc.uploadAvatar(fakeJpeg());
      await pumpEventQueue();
      final second = pc.profile!.avatarPath!;
      expect(second, endsWith('.jpg'));
      expect(storage.objects.containsKey(first), isFalse, reason: 'old photo cleaned up');
      expect(repo.row['avatar_path'], second);
    });

    test('invalid image is rejected before any upload', () async {
      await expectLater(pc.uploadAvatar(fakePng(size: 10)), throwsA(isA<AuthFailure>()));
      expect(storage.objects, isEmpty);
    });

    test('if saving the path fails, the uploaded file is rolled back', () async {
      repo.failNext = AuthFailure(AuthFailureKind.network);
      await expectLater(pc.uploadAvatar(fakePng()), throwsA(isA<AuthFailure>()));
      await pumpEventQueue();
      expect(storage.objects, isEmpty);
      expect(pc.profile!.hasAvatar, isFalse);
      expect(pc.avatarOp, AvatarOp.none);
    });

    test('deleteOwnFiles clears the photo reference before removing files', () async {
      await pc.uploadAvatar(fakePng());
      await pc.deleteOwnFiles();
      expect(repo.row['avatar_path'], isNull);
      expect(pc.profile!.hasAvatar, isFalse);
      expect(storage.objects, isEmpty);
    });

    test('removeAvatar clears path and file', () async {
      await pc.uploadAvatar(fakePng());
      await pc.removeAvatar();
      await pumpEventQueue();
      expect(pc.profile!.hasAvatar, isFalse);
      expect(storage.objects, isEmpty);
    });

    test('reduce-motion toggle is optimistic and reverts on failure', () async {
      await pc.setReduceMotion(true);
      expect(pc.reduceMotion, isTrue);
      repo.failNext = AuthFailure(AuthFailureKind.network);
      await expectLater(pc.setReduceMotion(false), throwsA(isA<AuthFailure>()));
      expect(pc.reduceMotion, isTrue);
    });

    test('email change keeps profile email in sync after confirmation', () async {
      service.emit(AuthEventType.userUpdated, testUser(email: 'new@example.com'));
      await pumpEventQueue();
      expect(pc.profile!.email, 'new@example.com');
    });
  });
}
