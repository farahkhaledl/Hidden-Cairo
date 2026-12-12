import 'dart:async';
import 'package:flutter/foundation.dart';

import '../core/constants/cairo_locations.dart';
import '../core/errors/app_exception.dart';
import '../models/collection/collection_models.dart';
import '../models/gamification/xp_progress.dart';
import '../models/location.dart';
import '../models/quests/quest.dart';
import '../repositories/collection_repository.dart';
import 'auth_controller.dart';
import 'favorites_controller.dart';
import 'gamification_controller.dart';
import 'quest_controller.dart';

/// Filter tabs on My Cairo Collection.
enum CollectionFilter {
  all('All Locations'),
  discovered('Discovered'),
  undiscovered('Undiscovered'),
  saved('Saved');

  const CollectionFilter(this.label);
  final String label;
}

/// Sort orders on My Cairo Collection.
enum CollectionSort {
  mapOrder('Map order'),
  recentlyDiscovered('Recently discovered'),
  alphabetical('A to Z');

  const CollectionSort(this.label);
  final String label;
}

/// Owns the signed-in explorer's collection (Member 4): discovered
/// landmarks, saved landmarks and photo memories.
///
/// It reuses, never duplicates, the other modules:
/// * discovery comes from Member 3's quest completions ([bindQuests]) and
///   Member 5's landmark check-ins ([bindGamification]);
/// * saved landmarks share state with Member 2's [FavoritesController], so
///   the heart on Location Details and the Saved Locations page always agree;
/// * XP and badges are read from Member 5, never granted here.
class CollectionController extends ChangeNotifier {
  CollectionController({
    required AuthController auth,
    required CollectionRepository repository,
    FavoritesController? favorites,
    List<Location>? locations,
  }) : _auth = auth,
       _repo = repository,
       _favorites = favorites ?? FavoritesController.instance,
       _locations = locations ?? CairoLocations.all {
    _auth.addListener(_onAuthChanged);
    _favorites.addListener(_onFavoritesChanged);
    _onAuthChanged();
  }

  final AuthController _auth;
  final CollectionRepository _repo;
  final FavoritesController _favorites;
  final List<Location> _locations;

  QuestController? _quests;
  GamificationController? _gamification;

  final Map<String, UserDiscovery> _discoveries = {};
  final Map<String, DateTime> _saved = {};
  List<PhotoMemory> _photos = const [];
  Map<String, String> _photoUrls = const {};

  /// Discoveries derived locally that the server doesn't have yet.
  final Map<String, UserDiscovery> _unsynced = {};

  bool _loading = false;
  bool _hasLoaded = false;
  AppException? _loadError;
  String? _loadedFor;
  Future<void>? _inFlightLoad;
  final Set<String> _busy = {};
  bool _disposed = false;

  // ------------------------------------------------------------------ reads

  List<Location> get locations => _locations;
  bool get isLoading => _loading;
  bool get hasLoaded => _hasLoaded;
  AppException? get loadError => _loadError;
  bool isBusy(String key) => _busy.contains(key);

  int get totalCount => _locations.length;
  int get discoveredCount => _discoveries.length;
  int get savedCount => _saved.length;
  int get photoCount => _photos.length;
  double get progress => totalCount == 0 ? 0 : discoveredCount / totalCount;

  bool isDiscovered(String locationId) => _discoveries.containsKey(locationId);
  UserDiscovery? discoveryFor(String locationId) => _discoveries[locationId];
  bool isSaved(String locationId) => _saved.containsKey(locationId);
  DateTime? savedAt(String locationId) => _saved[locationId];

  List<PhotoMemory> get photos => _photos;

  List<PhotoMemory> photosFor(String locationId) => [
    for (final p in _photos)
      if (p.locationId == locationId) p,
  ];

  /// Signed URL for [photo], or null while it can't be shown.
  String? photoUrl(PhotoMemory photo) => _photoUrls[photo.storagePath];

  Location? locationById(String id) {
    for (final l in _locations) {
      if (l.id == id) return l;
    }
    return null;
  }

  /// Locations after [filter] and [sort].
  List<Location> visibleLocations(
    CollectionFilter filter,
    CollectionSort sort,
  ) {
    final list =
        _locations.where((l) {
          return switch (filter) {
            CollectionFilter.all => true,
            CollectionFilter.discovered => isDiscovered(l.id),
            CollectionFilter.undiscovered => !isDiscovered(l.id),
            CollectionFilter.saved => isSaved(l.id),
          };
        }).toList();
    switch (sort) {
      case CollectionSort.mapOrder:
        break;
      case CollectionSort.alphabetical:
        list.sort((a, b) => a.name.compareTo(b.name));
      case CollectionSort.recentlyDiscovered:
        list.sort((a, b) {
          final da = _discoveries[a.id]?.discoveredAt;
          final db = _discoveries[b.id]?.discoveredAt;
          if (da == null && db == null) return 0;
          if (da == null) return 1; // undiscovered last
          if (db == null) return -1;
          return db.compareTo(da);
        });
    }
    return list;
  }

  /// Discovered locations, newest discovery first.
  List<Location> get discoveredLocations => visibleLocations(
    CollectionFilter.discovered,
    CollectionSort.recentlyDiscovered,
  );

  /// Saved locations, most recently saved first.
  List<Location> get savedLocations {
    final list = visibleLocations(
      CollectionFilter.saved,
      CollectionSort.mapOrder,
    );
    list.sort((a, b) => _saved[b.id]!.compareTo(_saved[a.id]!));
    return list;
  }

  // ------------------------------------------- Member 3 / Member 5 reading

  /// The quest that discovered [locationId]: the quest recorded with the
  /// discovery, else any completed quest at that landmark.
  Quest? completedQuestFor(String locationId) {
    final q = _quests;
    if (q == null) return null;
    final id = _discoveries[locationId]?.questId;
    if (id != null) {
      final quest = q.questById(id);
      if (quest != null) return quest;
    }
    for (final quest in q.questsForLocation(locationId)) {
      if (q.progressFor(quest.id)?.isCompleted ?? false) return quest;
    }
    return null;
  }

  /// All quests at [locationId] (for "related quest" information).
  List<Quest> questsAt(String locationId) =>
      _quests?.questsForLocation(locationId) ?? const [];

  /// XP recorded for discovering [locationId] (quest reward + check-in),
  /// read from Member 3 / Member 5. Zero when nothing was recorded.
  int rewardXpFor(String locationId) {
    var xp = 0;
    final quest = completedQuestFor(locationId);
    if (quest != null && (_quests?.progressFor(quest.id)?.xpGranted ?? false)) {
      xp += quest.xpReward;
    }
    for (final tx in _gamification?.transactions ?? const <XpTransaction>[]) {
      if (tx.source == XpSource.landmarkDiscovery &&
          tx.referenceId == 'landmark:$locationId') {
        xp += tx.amount;
      }
    }
    return xp;
  }

  /// How many of the landmarks' stories the explorer has unlocked (read).
  int get unlockedStoryCount =>
      _locations.where((l) => storyRewarded(l.id)).length;

  /// True once the story of [locationId] has paid its (one-time) XP.
  bool storyRewarded(String locationId) =>
      (_gamification?.transactions ?? const <XpTransaction>[]).any(
        (tx) =>
            tx.source == XpSource.storyUnlock &&
            tx.referenceId == 'story:$locationId',
      );

  // ------------------------------------------------------------ integration

  /// Starts following Member 3's quests: a completed quest discovers its
  /// landmark, now and on every later launch.
  void bindQuests(QuestController quests) {
    _quests?.removeListener(_onQuestsChanged);
    _quests?.removeCompletionListener(_onQuestCompleted);
    _quests = quests;
    quests.addListener(_onQuestsChanged);
    quests.addCompletionListener(_onQuestCompleted);
    _onQuestsChanged();
  }

  /// Starts following Member 5's landmark check-ins.
  void bindGamification(GamificationController gamification) {
    _gamification?.removeListener(_onGamificationChanged);
    _gamification = gamification;
    gamification.addListener(_onGamificationChanged);
    _onGamificationChanged();
  }

  void _onQuestCompleted(QuestCompletion c) {
    _discover([
      UserDiscovery(
        locationId: c.locationId,
        discoveredAt: c.completedAt ?? DateTime.now(),
        questId: c.quest.id,
        source: DiscoverySource.quest,
      ),
    ]);
  }

  void _onQuestsChanged() {
    final q = _quests;
    if (q == null || !_hasLoaded) return;
    final found = <UserDiscovery>[];
    for (final quest in q.quests) {
      final p = q.progressFor(quest.id);
      if (p == null || !p.isCompleted) continue;
      found.add(
        UserDiscovery(
          locationId: quest.locationId,
          discoveredAt: p.completedAt ?? DateTime.now(),
          questId: quest.id,
        ),
      );
    }
    _discover(found);
    notifyListeners(); // quest titles / XP may have changed
  }

  void _onGamificationChanged() {
    final g = _gamification;
    if (g == null) return;
    if (_hasLoaded) {
      final found = <UserDiscovery>[
        for (final tx in g.transactions)
          if (tx.source == XpSource.landmarkDiscovery &&
              (tx.referenceId?.startsWith('landmark:') ?? false))
            UserDiscovery(
              locationId: tx.referenceId!.substring('landmark:'.length),
              discoveredAt: tx.createdAt,
              source: DiscoverySource.checkIn,
            ),
      ];
      _discover(found);
    }
    notifyListeners(); // reward amounts may have changed
  }

  /// Adds new discoveries locally at once, then saves them. Repeats and
  /// unknown landmarks are ignored.
  void _discover(List<UserDiscovery> list) {
    final uid = _auth.userId;
    if (uid == null) return;
    final fresh = <UserDiscovery>[];
    for (final d in list) {
      if (locationById(d.locationId) == null) continue;
      final existing = _discoveries[d.locationId];
      if (existing != null) continue;
      _discoveries[d.locationId] = d;
      _unsynced[d.locationId] = d;
      fresh.add(d);
    }
    if (fresh.isNotEmpty) notifyListeners();
    if (_unsynced.isNotEmpty) unawaited(_flushDiscoveries(uid));
  }

  Future<void> _flushDiscoveries(String uid) async {
    final batch = _unsynced.values.toList();
    if (batch.isEmpty) return;
    try {
      await _repo.recordDiscoveries(uid, batch);
      if (_auth.userId != uid) return;
      for (final d in batch) {
        _unsynced.remove(d.locationId);
      }
    } on AppException catch (e) {
      // Kept in _unsynced; retried on the next load or discovery.
      if (kDebugMode) debugPrint('[collection] discovery not saved: $e');
    }
  }

  // ------------------------------------------------------------------- load

  void _onAuthChanged() {
    final uid = _auth.isSignedIn ? _auth.userId : null;
    if (uid == null) {
      if (_loadedFor != null || _discoveries.isNotEmpty || _saved.isNotEmpty) {
        _reset();
        _favorites.replaceAll(const {});
        _notify();
      }
      return;
    }
    if (_loadedFor != uid) {
      _reset();
      _loadedFor = uid;
      unawaited(load());
    }
  }

  void _reset() {
    _discoveries.clear();
    _saved.clear();
    _unsynced.clear();
    _photos = const [];
    _photoUrls = const {};
    _loadedFor = null;
    _loadError = null;
    _hasLoaded = false;
  }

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
    final uid = _auth.userId;
    if (uid == null) return;
    _loading = true;
    _loadError = null;
    _notify();
    try {
      final snap = await _repo.fetchAll(uid);
      if (_auth.userId != uid) return;
      for (final d in snap.discoveries) {
        if (locationById(d.locationId) != null) _discoveries[d.locationId] = d;
      }
      _saved
        ..clear()
        ..addAll({
          for (final s in snap.saved)
            if (locationById(s.locationId) != null) s.locationId: s.savedAt,
        });
      _photos = snap.photos;
      _hasLoaded = true;
      _favorites.replaceAll(_saved.keys);
      await _refreshPhotoUrls();
      // Quests and check-ins that finished before the collection loaded.
      _onQuestsChanged();
      _onGamificationChanged();
      if (_unsynced.isNotEmpty) unawaited(_flushDiscoveries(uid));
    } on AppException catch (e) {
      _loadError = e;
    } finally {
      _loading = false;
      _notify();
    }
  }

  Future<void> _refreshPhotoUrls() async {
    if (_photos.isEmpty) {
      _photoUrls = const {};
      return;
    }
    _photoUrls = await _repo.signedUrls([
      for (final p in _photos) p.storagePath,
    ]);
  }

  // -------------------------------------------------------------- saved

  String _requireUserId() =>
      _auth.userId ??
      (throw CollectionFailure(CollectionFailureKind.unauthenticated));

  /// Saves or unsaves [locationId]. Updates the UI at once, saves in the
  /// background and rolls back (throwing) if saving fails. Returns the new
  /// saved state.
  Future<bool> toggleSaved(String locationId) async {
    final uid = _requireUserId();
    if (locationById(locationId) == null) {
      throw CollectionFailure(CollectionFailureKind.notFound);
    }
    final key = 'save:$locationId';
    if (_busy.contains(key)) return isSaved(locationId);
    final nowSaved = !isSaved(locationId);
    return _persistSaved(uid, locationId, nowSaved);
  }

  Future<bool> _persistSaved(String uid, String locationId, bool saved) async {
    final key = 'save:$locationId';
    final previous = _saved[locationId];
    if (saved) {
      _saved[locationId] = DateTime.now();
    } else {
      _saved.remove(locationId);
    }
    _busy.add(key);
    _favorites.replaceAll(_saved.keys);
    _notify();
    try {
      await _repo.setSaved(uid, locationId, saved: saved);
      return saved;
    } on AppException {
      if (_auth.userId == uid) {
        if (previous != null) {
          _saved[locationId] = previous;
        } else {
          _saved.remove(locationId);
        }
        _favorites.replaceAll(_saved.keys);
      }
      rethrow;
    } finally {
      _busy.remove(key);
      _notify();
    }
  }

  /// Member 2's favorites changed (heart on Location Details): mirror the
  /// difference into the saved collection and persist it.
  void _onFavoritesChanged() {
    final uid = _auth.userId;
    if (uid == null || !_hasLoaded) return;
    final favs = _favorites.favoriteIds;
    final current = _saved.keys.toSet();
    if (favs.length == current.length && favs.containsAll(current)) return;
    for (final id in favs.difference(current)) {
      if (locationById(id) != null) {
        unawaited(_persistSaved(uid, id, true).catchError((Object _) => false));
      }
    }
    for (final id in current.difference(favs)) {
      unawaited(_persistSaved(uid, id, false).catchError((Object _) => true));
    }
  }

  // ------------------------------------------------------------- photos

  /// Uploads [bytes] as a photo memory at [locationId].
  Future<PhotoMemory> addPhoto({
    required String locationId,
    required Uint8List bytes,
    String? caption,
  }) async {
    final uid = _requireUserId();
    if (locationById(locationId) == null) {
      throw CollectionFailure(CollectionFailureKind.notFound);
    }
    PhotoMemoryValidator.validate(bytes);
    const key = 'photo:add';
    if (_busy.contains(key)) {
      throw CollectionFailure(
        CollectionFailureKind.uploadFailed,
        message: 'Your last photo is still uploading.',
      );
    }
    _busy.add(key);
    _notify();
    try {
      final photo = await _repo.addPhoto(
        uid,
        locationId: locationId,
        bytes: bytes,
        caption: caption,
      );
      if (_auth.userId == uid) {
        _photos = [photo, ..._photos];
        await _refreshPhotoUrls();
      }
      return photo;
    } finally {
      _busy.remove(key);
      _notify();
    }
  }

  /// Deletes one of the explorer's own photos.
  Future<void> deletePhoto(PhotoMemory photo) async {
    final uid = _requireUserId();
    // Only the signed-in user's own photos are ever deletable.
    if (photo.userId != uid || !_photos.any((p) => p.id == photo.id)) {
      throw CollectionFailure(CollectionFailureKind.notFound);
    }
    final key = 'photo:${photo.id}';
    if (_busy.contains(key)) return;
    _busy.add(key);
    _notify();
    try {
      await _repo.deletePhoto(uid, photo);
      if (_auth.userId == uid) {
        _photos = [
          for (final p in _photos)
            if (p.id != photo.id) p,
        ];
      }
    } finally {
      _busy.remove(key);
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_onAuthChanged);
    _favorites.removeListener(_onFavoritesChanged);
    _quests?.removeListener(_onQuestsChanged);
    _quests?.removeCompletionListener(_onQuestCompleted);
    _gamification?.removeListener(_onGamificationChanged);
    super.dispose();
  }
}
