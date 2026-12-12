import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/controllers/collection_controller.dart';
import 'package:hidden_cairo/core/constants/cairo_history.dart';
import 'package:hidden_cairo/core/constants/cairo_locations.dart';
import 'package:hidden_cairo/core/errors/app_exception.dart';
import 'package:hidden_cairo/models/collection/collection_models.dart';

import '../helpers/collection_fakes.dart';
import '../helpers/fakes.dart';
import 'quest_controller_test.dart' show playQuest;

void main() {
  late CollectionTestHarness h;

  setUp(() async {
    h = CollectionTestHarness();
    await h.settle();
  });
  tearDown(() => h.dispose());

  group('Historical content', () {
    test('every one of Member 2\'s seven landmarks has its own story', () {
      expect(CairoLocations.all, hasLength(7));
      final intros = <String>{};
      for (final l in CairoLocations.all) {
        final s = CairoHistory.byLocationId(l.id);
        expect(s, isNotNull, reason: l.id);
        expect(s!.sections.length, greaterThanOrEqualTo(3));
        expect(s.highlights, isNotEmpty);
        expect(s.period, isNotEmpty);
        intros.add(s.intro);
      }
      expect(intros, hasLength(7), reason: 'no repeated descriptions');
    });
  });

  group('Collection state', () {
    test('starts empty and loads from the repository', () async {
      expect(h.collection.hasLoaded, isTrue);
      expect(h.collection.discoveredCount, 0);
      expect(h.collection.totalCount, 7);
      expect(h.collection.progress, 0);
    });

    test('a completed Member 3 quest discovers its landmark and persists',
        () async {
      await playQuest(h, 'sultan_hassan_portal');
      await h.settle();
      final c = h.collection;
      expect(c.isDiscovered('sultan_hassan_mosque'), isTrue);
      expect(c.discoveredCount, 1);
      expect(c.progress, closeTo(1 / 7, 1e-9));
      expect(c.discoveryFor('sultan_hassan_mosque')!.questId,
          'sultan_hassan_portal');
      expect(c.completedQuestFor('sultan_hassan_mosque')!.id,
          'sultan_hassan_portal');
      expect(
        h.collectionRepo.discoveries[testUserId]!
            .containsKey('sultan_hassan_mosque'),
        isTrue,
      );
      // Not every landmark: the other six stay locked.
      expect(c.isDiscovered('saladin_citadel'), isFalse);
    });

    test('quests finished before the collection loaded are picked up',
        () async {
      await playQuest(h, 'sultan_hassan_portal');
      await h.settle();
      // A fresh controller (app restart) with an empty server: reconciles
      // from saved quest progress and writes the discovery.
      h.collectionRepo.discoveries.clear();
      final fresh = CollectionController(
        auth: h.authController,
        repository: h.collectionRepo,
      )..bindQuests(h.quests);
      await h.settle();
      expect(fresh.isDiscovered('sultan_hassan_mosque'), isTrue);
      expect(h.collectionRepo.discoveries[testUserId], isNotEmpty);
      fresh.dispose();
    });

    test('discovery is not duplicated when the same quest repeats', () async {
      await playQuest(h, 'sultan_hassan_portal');
      await h.settle();
      await h.collection.load();
      expect(h.collection.discoveredCount, 1);
      expect(h.collectionRepo.discoveries[testUserId], hasLength(1));
    });

    test('filters and sorting follow the user\'s progress', () async {
      final c = h.collection;
      await c.toggleSaved('al_muizz_street');
      await playQuest(h, 'sultan_hassan_portal');
      await h.settle();

      List<String> ids(CollectionFilter f, [CollectionSort s = CollectionSort.mapOrder]) =>
          [for (final l in c.visibleLocations(f, s)) l.id];

      expect(ids(CollectionFilter.all), hasLength(7));
      expect(ids(CollectionFilter.discovered), ['sultan_hassan_mosque']);
      expect(ids(CollectionFilter.undiscovered), hasLength(6));
      expect(ids(CollectionFilter.saved), ['al_muizz_street']);
      final az = [
        for (final l in c.visibleLocations(
            CollectionFilter.all, CollectionSort.alphabetical))
          l.name
      ];
      expect(az, [...az]..sort());
      expect(ids(CollectionFilter.all, CollectionSort.recentlyDiscovered).first,
          'sultan_hassan_mosque');
    });
  });

  group('Saved locations', () {
    test('toggle saves, persists, and mirrors Member 2\'s favorites',
        () async {
      final c = h.collection;
      expect(await c.toggleSaved('al_muizz_street'), isTrue);
      expect(c.isSaved('al_muizz_street'), isTrue);
      expect(c.savedCount, 1);
      expect(h.favorites.isFavorite('al_muizz_street'), isTrue);
      expect(h.collectionRepo.saved[testUserId]!.keys, ['al_muizz_street']);

      expect(await c.toggleSaved('al_muizz_street'), isFalse);
      expect(c.savedCount, 0);
      expect(h.favorites.isFavorite('al_muizz_street'), isFalse);
      expect(h.collectionRepo.saved[testUserId], isEmpty);
    });

    test('the heart on Location Details (Member 2) saves persistently',
        () async {
      h.favorites.toggle('bab_zuweila');
      await h.settle();
      expect(h.collection.isSaved('bab_zuweila'), isTrue);
      expect(h.collectionRepo.saved[testUserId]!.keys, ['bab_zuweila']);
      h.favorites.toggle('bab_zuweila');
      await h.settle();
      expect(h.collection.isSaved('bab_zuweila'), isFalse);
      expect(h.collectionRepo.saved[testUserId], isEmpty);
    });

    test('a failed save rolls back and reports a friendly error', () async {
      h.collectionRepo.failNext =
          CollectionFailure(CollectionFailureKind.network);
      await expectLater(
        h.collection.toggleSaved('bab_zuweila'),
        throwsA(isA<CollectionFailure>()),
      );
      expect(h.collection.isSaved('bab_zuweila'), isFalse);
      expect(h.favorites.isFavorite('bab_zuweila'), isFalse);
    });

    test('saved locations survive a restart (new controller)', () async {
      await h.collection.toggleSaved('al_azhar_mosque');
      final fresh = CollectionController(
        auth: h.authController,
        repository: h.collectionRepo,
        favorites: h.favorites,
      );
      await h.settle();
      expect(fresh.isSaved('al_azhar_mosque'), isTrue);
      fresh.dispose();
    });

    test('unknown landmark ids are rejected', () {
      expect(
        h.collection.toggleSaved('atlantis'),
        throwsA(isA<CollectionFailure>()),
      );
    });
  });

  group('Photo memories', () {
    test('add, list per landmark, and delete', () async {
      final c = h.collection;
      final photo = await c.addPhoto(
        locationId: 'saladin_citadel',
        bytes: fakeJpeg(),
        caption: ' Golden hour ',
      );
      expect(c.photoCount, 1);
      expect(c.photosFor('saladin_citadel'), [photo]);
      expect(c.photosFor('bab_zuweila'), isEmpty);
      expect(photo.caption, 'Golden hour');
      expect(photo.userId, testUserId);
      expect(c.photoUrl(photo), isNotNull);

      await c.deletePhoto(photo);
      expect(c.photoCount, 0);
      expect(h.collectionRepo.files, isEmpty);
    });

    test('rejects non-image files and oversized photos', () async {
      final bad = Uint8List(200); // zeros: no image header
      await expectLater(
        h.collection.addPhoto(locationId: 'saladin_citadel', bytes: bad),
        throwsA(isA<CollectionFailure>().having(
            (f) => f.kind, 'kind', CollectionFailureKind.invalidImage)),
      );
      final big = fakeJpeg(size: 5 * 1024 * 1024 + 1);
      await expectLater(
        h.collection.addPhoto(locationId: 'saladin_citadel', bytes: big),
        throwsA(isA<CollectionFailure>().having(
            (f) => f.kind, 'kind', CollectionFailureKind.imageTooLarge)),
      );
      expect(h.collection.photoCount, 0);
    });

    test('someone else\'s photo can never be deleted', () async {
      final foreign = PhotoMemory(
        id: 'x',
        userId: '22222222-2222-4222-8222-222222222222',
        locationId: 'saladin_citadel',
        storagePath: 'other/saladin_citadel-1.jpg',
        createdAt: DateTime.now(),
      );
      await expectLater(
        h.collection.deletePhoto(foreign),
        throwsA(isA<CollectionFailure>()),
      );
    });
  });

  group('Signed-out users', () {
    test('see nothing and cannot save', () async {
      final out = CollectionTestHarness(signedIn: false);
      await out.settle();
      expect(out.collection.discoveredCount, 0);
      await expectLater(
        out.collection.toggleSaved('bab_zuweila'),
        throwsA(isA<CollectionFailure>().having(
            (f) => f.kind, 'kind', CollectionFailureKind.unauthenticated)),
      );
      out.dispose();
    });
  });
}
