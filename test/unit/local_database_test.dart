import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/models/planned_visit.dart';
import 'package:hidden_cairo/services/local_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  // Real SQLite on the computer running the tests.
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  final db = LocalDatabase.instance;

  setUp(() => db.clearAll());

  test('PlannedVisit toMap / fromMap round trip', () {
    final visit = PlannedVisit(
      id: 1,
      locationId: 'bab_zuweila',
      locationName: 'Bab Zuweila',
      visitDate: DateTime(2027, 1, 5),
    );
    final copy = PlannedVisit.fromMap(visit.toMap());
    expect(copy.id, 1);
    expect(copy.locationId, 'bab_zuweila');
    expect(copy.visitDate, DateTime(2027, 1, 5));
  });

  test('create, read, update and delete a planned visit', () async {
    // Create
    await db.saveVisit(
      PlannedVisit(
        locationId: 'bab_zuweila',
        locationName: 'Bab Zuweila',
        visitDate: DateTime(2027, 1, 5),
      ),
    );

    // Read
    var visits = await db.getVisits();
    expect(visits, hasLength(1));
    final saved = visits.single;
    expect(saved.id, isNotNull);
    expect((await db.getVisitFor('bab_zuweila'))!.locationName, 'Bab Zuweila');

    // Update
    await db.updateVisit(saved.copyWith(visitDate: DateTime(2027, 2, 10)));
    expect(
      (await db.getVisitFor('bab_zuweila'))!.visitDate,
      DateTime(2027, 2, 10),
    );

    // Saving the same landmark again replaces it (no duplicate row)
    await db.saveVisit(saved.copyWith(visitDate: DateTime(2027, 3, 1)));
    expect(await db.getVisits(), hasLength(1));

    // Delete
    visits = await db.getVisits();
    await db.deleteVisit(visits.single.id!);
    expect(await db.getVisits(), isEmpty);
  });

  test('clearAll and restoreVisits (undo)', () async {
    for (final id in ['a', 'b']) {
      await db.saveVisit(
        PlannedVisit(
          locationId: id,
          locationName: id,
          visitDate: DateTime(2027),
        ),
      );
    }
    final before = await db.getVisits();
    await db.clearAll();
    expect(await db.getVisits(), isEmpty);
    await db.restoreVisits(before);
    expect(await db.getVisits(), hasLength(2));
  });
}
