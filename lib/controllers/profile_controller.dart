import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../core/utils/image_validator.dart';
import '../models/user_profile.dart';
import '../repositories/profile_repository.dart';
import '../services/avatar_storage_service.dart';
import 'auth_controller.dart';

enum AvatarOp { none, uploading, removing }

/// Owns the signed-in user's profile (name, username, photo, preferences).
///
/// PUBLIC API FOR OTHER MODULES: [profile] gives display name, username,
/// avatar URL and initials for headers, leaderboards, etc. It follows the
/// [AuthController] automatically (loads on login, clears on logout).
class ProfileController extends ChangeNotifier {
  ProfileController({
    required AuthController auth,
    required ProfileRepository repository,
    required AvatarStorageService storage,
  }) : _auth = auth,
       _repo = repository,
       _storage = storage {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthController _auth;
  final ProfileRepository _repo;
  final AvatarStorageService _storage;

  UserProfile? _profile;
  bool _loading = false;
  AuthFailure? _loadError;
  AvatarOp _avatarOp = AvatarOp.none;
  String? _loadedFor;

  UserProfile? get profile => _profile;
  bool get isLoading => _loading;
  AuthFailure? get loadError => _loadError;
  AvatarOp get avatarOp => _avatarOp;
  bool get reduceMotion => _profile?.reduceMotion ?? false;

  void _onAuthChanged() {
    final user = _auth.isSignedIn ? _auth.user : null;
    if (user == null) {
      if (_profile != null || _loadedFor != null) {
        _profile = null;
        _loadedFor = null;
        _loadError = null;
        notifyListeners();
      }
      return;
    }
    if (_loadedFor != user.id) {
      _loadedFor = user.id;
      unawaited(load());
    } else if (_profile != null && _profile!.email != user.email) {
      _profile = _profile!.copyWith(email: user.email);
      notifyListeners();
    }
  }

  Future<void>? _inFlightLoad;

  /// Loads the profile. A call made while a load is already running joins
  /// it (and completes when the data is actually there) instead of returning
  /// early.
  Future<void> load() {
    final running = _inFlightLoad;
    if (running != null) return running;
    final f = _load();
    _inFlightLoad = f;
    return f.whenComplete(() {
      if (identical(_inFlightLoad, f)) _inFlightLoad = null;
    });
  }

  Future<void> _load() async {
    final user = _auth.user;
    if (user == null) return;
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      var p = await _repo.fetch(user.id, email: user.email);
      p = await _withSignedUrl(p);
      if (_auth.user?.id == user.id) _profile = p; // ignore stale results
    } on AuthFailure catch (f) {
      _loadError = f;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<UserProfile> _withSignedUrl(UserProfile p) async {
    if (!p.hasAvatar) return p;
    final url = await _storage.signedUrl(p.avatarPath!);
    return url == null ? p : p.copyWith(avatarUrl: url);
  }

  UserProfile _requireProfile() =>
      _profile ?? (throw AuthFailure(AuthFailureKind.notFound));

  /// Saves name/username. Throws [AuthFailure] (e.g. usernameTaken).
  Future<void> save(ProfileUpdate update) async {
    final current = _requireProfile();
    if (!update.differsFrom(current)) return;
    final updated = await _repo.update(
      current.id,
      update,
      email: current.email,
    );
    _profile = updated.copyWith(avatarUrl: current.avatarUrl);
    notifyListeners();
  }

  Future<bool> isUsernameAvailable(String username) async {
    if (username == _profile?.username) return true;
    try {
      return await _repo.isUsernameAvailable(username);
    } on AuthFailure {
      return true; // can't check right now; the DB unique index still guards
    }
  }

  /// Validates, uploads and swaps the profile photo.
  /// Order: upload new → point profile at it → delete old. If pointing fails,
  /// the new object is removed so no orphan is left behind.
  Future<void> uploadAvatar(Uint8List bytes) async {
    if (_avatarOp != AvatarOp.none) return;
    final current = _requireProfile();
    final type = AvatarImageValidator.validate(bytes);
    _setAvatarOp(AvatarOp.uploading);
    String? newPath;
    try {
      newPath = await _storage.upload(current.id, bytes, type);
      await _repo.setAvatarPath(current.id, newPath);
      final old = current.avatarPath;
      if (old != null && old != newPath) {
        unawaited(_storage.remove([old]).catchError((_) {}));
      }
      final url = await _storage.signedUrl(newPath);
      _profile = (_profile ?? current).copyWith(
        avatarPath: newPath,
        avatarUrl: url,
      );
    } catch (e) {
      if (newPath != null) {
        unawaited(_storage.remove([newPath]).catchError((_) {}));
      }
      throw e is AuthFailure
          ? e
          : AuthFailure(AuthFailureKind.uploadFailed, cause: e);
    } finally {
      _setAvatarOp(AvatarOp.none);
    }
  }

  Future<void> removeAvatar() async {
    if (_avatarOp != AvatarOp.none) return;
    final current = _requireProfile();
    final old = current.avatarPath;
    if (old == null) return;
    _setAvatarOp(AvatarOp.removing);
    try {
      await _repo.setAvatarPath(current.id, null);
      _profile = (_profile ?? current).copyWith(clearAvatar: true);
      unawaited(_storage.remove([old]).catchError((_) {}));
    } finally {
      _setAvatarOp(AvatarOp.none);
    }
  }

  /// Optimistic toggle; reverts on failure.
  Future<void> setReduceMotion(bool value) async {
    final current = _requireProfile();
    _profile = current.copyWith(reduceMotion: value);
    notifyListeners();
    try {
      await _repo.setReduceMotion(current.id, value);
    } catch (e) {
      _profile = _profile?.copyWith(reduceMotion: !value);
      notifyListeners();
      rethrow;
    }
  }

  /// Deletes every object in the user's avatar folder (account deletion).
  ///
  /// The profile's photo reference is cleared first, so if account deletion
  /// fails afterwards the (still existing) profile never points at a file
  /// that was already removed. Throws if anything fails; the caller decides
  /// how to report it.
  Future<void> deleteOwnFiles() async {
    final id = _auth.user?.id;
    if (id == null) return;
    if (_profile?.hasAvatar ?? false) {
      await _repo.setAvatarPath(id, null);
      _profile = _profile?.copyWith(clearAvatar: true);
      notifyListeners();
    }
    final files = await _storage.listOwn(id);
    await _storage.remove(files);
  }

  void _setAvatarOp(AvatarOp op) {
    _avatarOp = op;
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
