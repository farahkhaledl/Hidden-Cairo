import '../../core/routing/app_router.dart';
import '../../core/routing/app_routes.dart';
import 'collection_details_screen.dart';
import 'discovered_locations_screen.dart';
import 'discovery_details_screen.dart';
import 'historical_story_screen.dart';
import 'my_cairo_collection_screen.dart';
import 'photo_memories_screen.dart';
import 'saved_locations_screen.dart';
import 'widgets/collection_widgets.dart';

/// Registers Member 4's protected collection routes with [AppRouter].
///
/// The three landmark pages accept Member 2's `Location` or a location id,
/// like `AppRoutes.locationDetails`, so any module can open them.
void registerCollectionRoutes() {
  AppRouter.register(
    AppRoutes.collection,
    (_, __) => const MyCairoCollectionScreen(),
  );
  AppRouter.register(
    AppRoutes.discoveredLocations,
    (_, __) => const DiscoveredLocationsScreen(),
  );
  AppRouter.register(
    AppRoutes.savedLocations,
    (_, __) => const SavedLocationsScreen(),
  );
  AppRouter.register(
    AppRoutes.photoMemories,
    (_, args) =>
        PhotoMemoriesScreen(initialLocationId: args is String ? args : null),
  );
  AppRouter.register(AppRoutes.collectionDetails, (_, args) {
    final l = resolveLocationArg(args);
    return l == null
        ? const CollectionMissingView()
        : CollectionDetailsScreen(location: l);
  });
  AppRouter.register(AppRoutes.historicalStory, (_, args) {
    final l = resolveLocationArg(args);
    return l == null
        ? const CollectionMissingView()
        : HistoricalStoryScreen(location: l);
  });
  AppRouter.register(AppRoutes.discoveryDetails, (_, args) {
    final l = resolveLocationArg(args);
    return l == null
        ? const CollectionMissingView()
        : DiscoveryDetailsScreen(location: l);
  });
}
