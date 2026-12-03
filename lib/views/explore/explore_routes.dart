import 'package:flutter/widgets.dart';

import '../../core/constants/cairo_locations.dart';
import '../../core/routing/app_router.dart';
import '../../core/routing/app_routes.dart';
import '../../models/location.dart';
import 'categories_screen.dart';
import 'explore_shell.dart';
import 'filter_locations_screen.dart';
import 'location_details_screen.dart';
import 'nearby_locations_screen.dart';
import 'search_locations_screen.dart';

/// Registers Member 2's exploration & map screens with [AppRouter].
void registerExploreRoutes() {
  AppRouter.register(AppRoutes.explore, (_, __) => const ExploreShell());
  AppRouter.register(
    AppRoutes.categories,
    (_, __) => const CategoriesScreen(),
  );
  AppRouter.register(
    AppRoutes.nearby,
    (_, __) => const NearbyLocationsScreen(),
  );
  AppRouter.register(
    AppRoutes.filter,
    (_, args) => FilterLocationsScreen(
      initialCategories: args is Set<LocationCategory>
          ? args
          : const <LocationCategory>{},
    ),
  );
  AppRouter.register(
    AppRoutes.search,
    (_, __) => const SearchLocationsScreen(),
  );
  AppRouter.register(
    AppRoutes.locationDetails,
    (_, args) {
      final location = switch (args) {
        Location loc => loc,
        String id => CairoLocations.byId(id) ?? CairoLocations.all.first,
        _ => CairoLocations.all.first,
      };
      return LocationDetailsScreen(location: location);
    },
  );
}

/// Convenience helper for tests/navigation.
Widget buildExploreHome(BuildContext context) => const ExploreShell();
