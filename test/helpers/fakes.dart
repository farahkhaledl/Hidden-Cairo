import 'dart:async';
import 'dart:typed_data';

import 'package:hidden_cairo/core/errors/app_exception.dart';
import 'package:hidden_cairo/core/utils/image_validator.dart';
import 'package:hidden_cairo/models/auth_event.dart';
import 'package:hidden_cairo/models/user_profile.dart';
import 'package:hidden_cairo/repositories/profile_repository.dart';
import 'package:hidden_cairo/services/auth_service.dart';
import 'package:hidden_cairo/services/avatar_storage_service.dart';
import 'package:hidden_cairo/services/image_picker_service.dart';

const testUserId = '11111111-1111-4111-8111-111111111111';
const testEmail = 'malak@example.com';
const testPassword = 'Sphinx2026';

AuthUser testUser({String email = testEmail, String? pendingEmail}) => AuthUser(
      id: testUserId,
      email: email,
      createdAt: DateTime(2026, 3, 14),
      emailConfirmed: true,
      pendingEmail: pendingEmail,
    );

/// In-memory AuthService with call counting and configurable failures.
class FakeAuthService implements AuthService {
  FakeAuthService({AuthUser? signedInAs, this.requireEmailConfirmation = false})
      : _user = signedInAs;

  AuthUser? _user;
  bool requireEmailConfirmation;
  final _events = StreamController<AuthEvent>.broadcast();

  /// Next call throws this, then it resets.
  AuthFailure? failNext;

  /// When set, operations wait for this before completing (to test loading).
  Completer<void>? gate;

  int signInCalls = 0;
  int signUpCalls = 0;
  int resetCalls = 0;
  int signOutCalls = 0;
  int deleteCalls = 0;
  String? lastPasswordSet;
  String? lastEmailChange;

  Future<void> _step() async {
    if (gate != null) await gate!.future;
    final f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  void emit(AuthEventType type, [AuthUser? user]) {
    if (type == AuthEventType.signedOut) _user = null;
    if (user != null) _user = user;
    _events.add(AuthEvent(type, user ?? _user));
  }

  /// Simulates an auth-stream error (e.g. an expired email link).
  void emitError(Object error) => _events.addError(error);

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthEvent> get events => _events.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    await _step();
    if (password != testPassword) throw AuthFailure(AuthFailureKind.invalidCredentials);
    _user = testUser(email: email);
  }

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    signUpCalls++;
    await _step();
    if (!requireEmailConfirmation) _user = testUser(email: email);
    return SignUpResult(needsEmailConfirmation: requireEmailConfirmation);
  }

  @override
  Future<void> resendConfirmation(String email) => _step();

  @override
  Future<void> sendPasswordReset(String email) async {
    resetCalls++;
    await _step();
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    await _step();
    lastPasswordSet = newPassword;
  }

  @override
  Future<void> verifyPassword(String password) async {
    await _step();
    if (password != testPassword) throw AuthFailure(AuthFailureKind.invalidCredentials);
  }

  @override
  Future<void> requestEmailChange(String newEmail) async {
    await _step();
    lastEmailChange = newEmail;
    _user = testUser(pendingEmail: newEmail);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _user = null;
  }

  /// Makes only the delete RPC fail (password verification still passes).
  AuthFailure? failDeleteWith;

  @override
  Future<void> deleteAccount() async {
    deleteCalls++;
    await _step();
    final f = failDeleteWith;
    if (f != null) throw f;
    _user = null;
  }

  Future<void> close() => _events.close();
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({Map<String, dynamic>? row})
      : row = row ??
            {
              'id': testUserId,
              'full_name': 'Malak Hassan',
              'username': 'malak_explorer',
              'avatar_path': null,
              'reduce_motion': false,
              'created_at': '2026-03-14T10:00:00Z',
            };

  Map<String, dynamic> row;
  final Set<String> takenUsernames = {'taken_name'};
  AuthFailure? failNext;
  int fetchCalls = 0;
  int updateCalls = 0;

  void _maybeFail() {
    final f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  @override
  Future<UserProfile> fetch(String userId, {required String email}) async {
    fetchCalls++;
    _maybeFail();
    return UserProfile.fromMap(row, email: email);
  }

  @override
  Future<UserProfile> update(String userId, ProfileUpdate update, {required String email}) async {
    updateCalls++;
    _maybeFail();
    if (update.username != null && takenUsernames.contains(update.username)) {
      throw AuthFailure(AuthFailureKind.usernameTaken);
    }
    row = {...row, ...update.toMap()};
    return UserProfile.fromMap(row, email: email);
  }

  @override
  Future<void> setAvatarPath(String userId, String? path) async {
    _maybeFail();
    row = {...row, 'avatar_path': path};
  }

  @override
  Future<void> setReduceMotion(String userId, bool value) async {
    _maybeFail();
    row = {...row, 'reduce_motion': value};
  }

  @override
  Future<bool> isUsernameAvailable(String username) async =>
      !takenUsernames.contains(username);
}

class FakeAvatarStorage implements AvatarStorageService {
  final Map<String, Uint8List> objects = {};
  AuthFailure? failUpload;
  int _n = 1700000000000;

  @override
  Future<String> upload(String userId, Uint8List bytes, AvatarImageType type) async {
    final f = failUpload;
    if (f != null) {
      failUpload = null;
      throw f;
    }
    final path = '$userId/${_n++}.${type.extension}';
    objects[path] = bytes;
    return path;
  }

  /// Returns null so widgets fall back to initials (no network in tests).
  @override
  Future<String?> signedUrl(String path) async => null;

  @override
  Future<void> remove(List<String> paths) async => paths.forEach(objects.remove);

  @override
  Future<List<String>> listOwn(String userId) async =>
      objects.keys.where((k) => k.startsWith('$userId/')).toList();
}

class FakeImagePicker implements ImagePickerService {
  FakeImagePicker(this.result);
  Uint8List? result;

  @override
  Future<Uint8List?> pick(PhotoSource source) async => result;
}

/// Minimal valid PNG header padded to pass the size floor.
Uint8List fakePng({int size = 512}) {
  final b = Uint8List(size);
  b.setAll(0, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  return b;
}

Uint8List fakeJpeg({int size = 512}) {
  final b = Uint8List(size);
  b.setAll(0, [0xFF, 0xD8, 0xFF, 0xE0]);
  return b;
}
