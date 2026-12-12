import 'package:flutter/foundation.dart';

/// In-memory favorites state shared across Member 2 exploration pages.
class FavoritesController extends ChangeNotifier {
  FavoritesController._();

  static final FavoritesController instance = FavoritesController._();

  final Set<String> _favoriteIds = <String>{};

  Set<String> get favoriteIds => Set<String>.unmodifiable(_favoriteIds);

  bool isFavorite(String locationId) => _favoriteIds.contains(locationId);

  bool toggle(String locationId) {
    final added = !_favoriteIds.contains(locationId);
    if (added) {
      _favoriteIds.add(locationId);
    } else {
      _favoriteIds.remove(locationId);
    }
    notifyListeners();
    return added;
  }

  /// Replaces the whole set (Member 4's persisted Saved Locations loading or
  /// changing it). Does nothing, and notifies nobody, if nothing differs.
  void replaceAll(Iterable<String> ids) {
    final next = ids.toSet();
    if (next.length == _favoriteIds.length && next.containsAll(_favoriteIds)) {
      return;
    }
    _favoriteIds
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  @visibleForTesting
  void clear() {
    _favoriteIds.clear();
    notifyListeners();
  }
}
