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

  @visibleForTesting
  void clear() {
    _favoriteIds.clear();
    notifyListeners();
  }
}
