import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/core/constants/cairo_locations.dart';
import 'package:hidden_cairo/views/explore/explore_routes.dart';
import 'package:hidden_cairo/views/explore/explore_shell.dart';
import 'package:hidden_cairo/views/explore/widgets/map_location_marker.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets(
    'ExploreShell opens on Interactive Map with 7 markers and 4 tabs',
    (tester) async {
      usePhoneSize(tester);
      final h = TestHarness(signedIn: true);
      addTearDown(h.dispose);

      await tester.pumpWidget(h.app(home: (_) => const ExploreShell()));
      registerExploreRoutes();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Hidden Cairo'), findsOneWidget);
      expect(find.byType(MapLocationMarker), findsNWidgets(7));
      expect(find.text('Explore Categories'), findsOneWidget);
      expect(find.text('Nearby Locations'), findsOneWidget);

      // Bottom navigation tabs
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    },
  );

  testWidgets('Tapping a marker opens LocationDetailsScreen', (tester) async {
    usePhoneSize(tester);
    final h = TestHarness(signedIn: true);
    addTearDown(h.dispose);

    await tester.pumpWidget(h.app(home: (_) => const ExploreShell()));
    registerExploreRoutes();
    await tester.pump(const Duration(milliseconds: 600));

    final firstLocation = CairoLocations.all.first;
    final markerFinder = find.byWidgetPredicate(
      (w) => w is MapLocationMarker && w.location.id == firstLocation.id,
    );
    expect(markerFinder, findsOneWidget);

    await tester.tap(markerFinder);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(firstLocation.name), findsWidgets);
    expect(find.text(firstLocation.description), findsOneWidget);
    expect(find.text('HISTORICAL FACTS'), findsOneWidget);

    // Toggle favorite and verify it persists when reopening
    expect(find.text('Favorite'), findsOneWidget);
    await tester.tap(find.text('Favorite'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Saved'), findsOneWidget);

    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(markerFinder);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('Nearby Locations sheet and bottom tabs work', (tester) async {
    usePhoneSize(tester);
    final h = TestHarness(signedIn: true);
    addTearDown(h.dispose);

    await tester.pumpWidget(h.app(home: (_) => const ExploreShell()));
    registerExploreRoutes();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text('Nearby Locations'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Curated landmarks across Old Cairo.'), findsOneWidget);
    expect(find.text('View Details'), findsWidgets);

    // Pop back to ExploreMapScreen
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 400));

    // Open Categories from map pill
    await tester.tap(find.text('Explore Categories'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Explore Categories'), findsWidgets);

    // Select a category and open a location (scroll to it first: it sits
    // below the fold on a phone-sized screen).
    await tester.ensureVisible(find.text('Architectural'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Architectural'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Sultan Hassan Mosque'), findsOneWidget);
    expect(find.text('Saladin Citadel'), findsNothing);

    // The category's back arrow returns to all categories, then the normal
    // back button returns to the map.
    await tester.tap(find.byTooltip('All Categories'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 400));

    // Open Search from map header shortcut
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Search Landmarks'), findsOneWidget);

    // Search by keyword & verify empty + clear
    await tester.enterText(find.byType(TextField), 'Saladin');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Saladin Citadel'), findsOneWidget);
    expect(find.text('Bab Zuweila'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzzzzz');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('No matching landmarks'), findsOneWidget);

    await tester.tap(find.text('Clear Search'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('7 LANDMARKS'), findsOneWidget);

    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 400));

    // Switch to Profile tab
    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('My Profile'), findsOneWidget);
  });
}
