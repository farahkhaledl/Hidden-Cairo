import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../models/gamification/leaderboard_entry.dart';
import '../repositories/leaderboard_repository.dart';
import '../services/avatar_storage_service.dart';
import 'auth_controller.dart';

/// Owns the Weekly and All-Time explorer leaderboard rankings (Member 5).
///
/// Resolves signed avatar URLs through Member 1's [AvatarStorageService]
/// (leveraging the `avatars_select` policy that allows viewing current avatars).
class LeaderboardController extends ChangeNotifier {
  LeaderboardController({
    required AuthController auth,
    required LeaderboardRepository repository,
    required AvatarStorageService storage,
  })  : _auth = auth,
        _repo = repository,
        _storage = storage {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthController _auth;
  final LeaderboardRepository _repo;
  final AvatarStorageService _storage;

  LeaderboardPeriod _period = LeaderboardPeriod.allTime;
  List<LeaderboardEntry> _entries = const [];
  bool _loading = false;
  AppException? _loadError;
  String? _loadedFor;

  LeaderboardPeriod get period => _period;
  List<LeaderboardEntry> get entries => _entries;
  bool get isLoading => _loading;
  AppException? get loadError => _loadError;

  List<LeaderboardEntry> get podium => _entries.take(3).toList();
  List<LeaderboardEntry> get rest =>
      _entries.length > 3 ? _entries.sublist(3) : const [];

  LeaderboardEntry? get currentUserEntry =>
      _entries.where((e) => e.isCurrentUser).firstOrNull;

  void _onAuthChanged() {
    final user = _auth.isSignedIn ? _auth.user : null;
    if (user == null) {
      if (_entries.isNotEmpty || _loadedFor != null) {
        _entries = const [];
        _loadedFor = null;
        _loadError = null;
        notifyListeners();
      }
      return;
    }
    if (_loadedFor != user.id) {
      _loadedFor = user.id;
      unawaited(load());
    }
  }

  Future<void> setPeriod(LeaderboardPeriod next) async {
    if (_period == next) return;
    _period = next;
    notifyListeners();
    await load();
  }

  Future<void> load() async {
    final uid = _auth.userId;
    if (uid == null) return;
    final activePeriod = _period;
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      final raw = await _repo.fetchLeaderboard(
        period: activePeriod,
        currentUserId: uid,
      );
      final resolved = await Future.wait(
        raw.map((e) async {
          if (e.avatarPath == null || e.avatarPath!.isEmpty) return e;
          final url = await _storage.signedUrl(e.avatarPath!);
          return url == null ? e : e.copyWith(avatarUrl: url);
        }),
      );
      if (_auth.userId == uid && _period == activePeriod) {
        _entries = resolved;
      }
    } on AppException catch (e) {
      _loadError = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}

