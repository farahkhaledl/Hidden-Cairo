import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/core/constants/cairo_history.dart';
import 'package:hidden_cairo/core/constants/cairo_locations.dart';
import 'package:hidden_cairo/services/quest_photo_picker.dart';
import 'package:hidden_cairo/views/collection/collection_details_screen.dart';
import 'package:hidden_cairo/views/collection/discovered_locations_screen.dart';
import 'package:hidden_cairo/views/collection/discovery_details_screen.dart';
import 'package:hidden_cairo/views/collection/historical_story_screen.dart';
import 'package:hidden_cairo/views/collection/my_cairo_collection_screen.dart';
import 'package:hidden_cairo/views/collection/photo_memories_screen.dart';
import 'package:hidden_cairo/views/collection/saved_locations_screen.dart';

import '../helpers/collection_fakes.dart';
import '../helpers/quest_fakes.dart';
import '../unit/quest_controller_test.dart' show playQuest;

void main() {
  late CollectionTestHarness h;

  setUp(() {
    h = CollectionTestHarness();
  });
  tearDown(() => h.dispose());

  /// Runs controller work on the real clock (widget tests use fake time).
  Future<void> real(WidgetTester t, Future<void> Function() body) async {
    await t.runAsync(() async {
      await body();
      await h.settle();
    });
    await t.pump();
  }

  Future<void> show(WidgetTester t, Widget screen) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await real(t, () async {});
    await t.pumpWidget(h.mount(screen));
    await t.pumpAndSettle();
  }

  final sultan = CairoLocations.byId('sultan_hassan_mosque')!;
  final muizz = CairoLocations.byId('al_muizz_street')!;

  testWidgets('My Cairo Collection shows progress and all seven landmarks',
      (t) async {
    await show(t, const MyCairoCollectionScreen());
    expect(find.text('My Cairo Collection'), findsOneWidget);
    expect(find.text('0 of 7 locations discovered'), findsOneWidget);
    final list = find.byType(Scrollable).first;
    for (final l in CairoLocations.all) {
      await t.scrollUntilVisible(find.text(l.name), 400, scrollable: list);
      expect(find.text(l.name), findsOneWidget);
    }
  });

  testWidgets('progress, saved and filters update from user activity',
      (t) async {
    await show(t, const MyCairoCollectionScreen());
    await real(t, () async {
      await playQuest(h, 'sultan_hassan_portal');
      await h.collection.toggleSaved(muizz.id);
    });
    await t.pumpAndSettle();
    expect(find.text('1 of 7 locations discovered'), findsOneWidget);

    Future<void> chip(String label) async {
      final f = find.widgetWithText(ChoiceChip, label);
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await chip('Discovered');
    expect(find.text(sultan.name), findsOneWidget);
    expect(find.text(muizz.name), findsNothing);

    await chip('Saved');
    expect(find.text(muizz.name), findsOneWidget);
    expect(find.text(sultan.name), findsNothing);
  });

  testWidgets('empty Discovered and Saved pages explain themselves',
      (t) async {
    await show(t, const DiscoveredLocationsScreen());
    expect(find.text('No discoveries yet'), findsOneWidget);
    await show(t, const SavedLocationsScreen());
    expect(find.text('Nothing saved yet'), findsOneWidget);
  });

  testWidgets('Saved page lists saves and removing one updates at once',
      (t) async {
    await real(t, () => h.collection.toggleSaved(muizz.id));
    await show(t, const SavedLocationsScreen());
    expect(find.text(muizz.name), findsOneWidget);
    await t.tap(find.byTooltip('Remove from saved'));
    await real(t, () async {});
    await t.pumpAndSettle();
    expect(find.text('Nothing saved yet'), findsOneWidget);
    expect(h.collection.isSaved(muizz.id), isFalse);
  });

  testWidgets('Discovered page shows date, quest and opens the story',
      (t) async {
    await real(t, () => playQuest(h, 'sultan_hassan_portal'));
    await show(t, const DiscoveredLocationsScreen());
    expect(find.text(sultan.name), findsOneWidget);
    expect(find.textContaining('Sultan Hassan'), findsWidgets);
    await t.tap(find.text('Story').first);
    await t.pumpAndSettle();
    expect(find.byType(HistoricalStoryScreen), findsOneWidget);
  });

  testWidgets('Historical Story shows the full story and navigates',
      (t) async {
    await show(t, HistoricalStoryScreen(location: sultan));
    expect(find.text('Historical Story'), findsOneWidget);
    // The story is plain text: its first paragraph is shown.
    final story = CairoHistory.byLocationId(sultan.id)!;
    expect(find.text(story.paragraphs.first), findsOneWidget);
    expect(find.text('${story.era} · ${story.period}'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Discovery Details'), 300);
    await t.tap(find.text('Discovery Details'));
    await t.pumpAndSettle();
    expect(find.byType(DiscoveryDetailsScreen), findsOneWidget);
    expect(find.text('Locked'), findsWidgets);
  });

  testWidgets('Discovery Details reflects a completed quest', (t) async {
    await real(t, () => playQuest(h, 'sultan_hassan_portal'));
    await show(t, DiscoveryDetailsScreen(location: sultan));
    expect(find.text('Landmark Discovered'), findsOneWidget);
    expect(find.text('Discovered'), findsWidgets);
  });

  testWidgets('Collection Details links to story and saves', (t) async {
    await show(t, CollectionDetailsScreen(location: muizz));
    await t.scrollUntilVisible(find.text('Save for Later'), 300);
    await t.tap(find.text('Save for Later'));
    await real(t, () async {});
    await t.pumpAndSettle();
    expect(h.collection.isSaved(muizz.id), isTrue);
    await t.scrollUntilVisible(find.text('Read the Historical Story'), -300);
    await t.tap(find.text('Read the Historical Story'));
    await t.pumpAndSettle();
    expect(find.byType(HistoricalStoryScreen), findsOneWidget);
  });

  testWidgets('Photo Memories: empty state, upload and delete with confirm',
      (t) async {
    await show(t, const PhotoMemoriesScreen());
    expect(find.text('No memories yet'), findsOneWidget);

    h.picker.queue.add(PickedQuestPhoto(bytes: fakeJpeg(), name: 'a.jpg'));
    await t.tap(find.text('Add a Photo').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Gallery'));
    await t.pumpAndSettle();
    await t.tap(find.descendant(
      of: find.byType(BottomSheet),
      matching: find.widgetWithText(ChoiceChip, 'Bab Zuweila'),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('Save Memory'));
    await real(t, () async {});
    await t.pumpAndSettle();
    expect(h.collection.photoCount, 1);
    expect(find.text('No memories yet'), findsNothing);

    await t.tap(find.bySemanticsLabel(RegExp('Photo at Bab Zuweila')));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete Photo'));
    await t.pumpAndSettle();
    expect(find.text('Delete this photo?'), findsOneWidget);
    // Cancel keeps it.
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(h.collection.photoCount, 1);
    await t.tap(find.text('Delete Photo'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await real(t, () async {});
    await t.pumpAndSettle();
    expect(h.collection.photoCount, 0);
  });
}
