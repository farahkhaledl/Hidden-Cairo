import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/planned_visit.dart';

/// Offline storage on the device with SQLite (sqflite).
///
/// Supabase stays the main backend. This database only keeps the user's
/// planned visits, which work without internet.
class LocalDatabase {
  LocalDatabase._();

  static final LocalDatabase instance = LocalDatabase._();

  static const String _fileName = 'hidden_cairo.db';
  static const String _table = 'planned_visits';

  // Version 1: id, location_id, location_name, visit_date.
  // Version 2: adds the note column (see _onUpgrade).
  static const int _version = 2;

  Database? _db;

  /// Goes up by one after every write, so a screen that is already open
  /// (the dashboard) knows it should read the visits again.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// Opens the database the first time it is needed.
  Future<Database> get database async {
    if (_db != null) return _db!;
    final folder = await getDatabasesPath();
    final path = join(folder, _fileName);
    debugPrint('LocalDatabase: opening $path');
    _db = await openDatabase(
      path,
      version: _version,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  /// Runs once, when the database file is created.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_table (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        location_id TEXT NOT NULL UNIQUE,
        location_name TEXT NOT NULL,
        visit_date TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT ''
      )
    ''');
  }

  /// Runs when an older database file is opened by a newer app version.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    debugPrint('LocalDatabase: upgrade $oldVersion -> $newVersion');
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE $_table ADD COLUMN note TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  /// Create. A landmark has one plan, so saving it again replaces
  /// the old date (ConflictAlgorithm.replace on the UNIQUE location_id).
  Future<void> saveVisit(PlannedVisit visit) async {
    final db = await database;
    final map = visit.toMap()..remove('id');
    await db.insert(
      _table,
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    changes.value++;
  }

  /// Read all, soonest visit first.
  Future<List<PlannedVisit>> getVisits() async {
    final db = await database;
    final rows = await db.query(_table, orderBy: 'visit_date ASC');
    return rows.map(PlannedVisit.fromMap).toList();
  }

  /// Read one, with a parameterized query (where + whereArgs).
  Future<PlannedVisit?> getVisitFor(String locationId) async {
    final db = await database;
    final rows = await db.query(
      _table,
      where: 'location_id = ?',
      whereArgs: [locationId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PlannedVisit.fromMap(rows.first);
  }

  /// Update one: changes the date of a saved visit.
  Future<void> updateVisit(PlannedVisit visit) async {
    final db = await database;
    await db.update(
      _table,
      visit.toMap(),
      where: 'id = ?',
      whereArgs: [visit.id],
    );
    changes.value++;
  }

  /// Delete one.
  Future<void> deleteVisit(int id) async {
    final db = await database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
    changes.value++;
  }

  /// Puts back several visits in one go (a batch), used by "Undo" after
  /// clearing the list.
  Future<void> restoreVisits(List<PlannedVisit> visits) async {
    final db = await database;
    final batch = db.batch();
    for (final visit in visits) {
      batch.insert(
        _table,
        visit.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
    changes.value++;
  }

  /// Delete all, inside a transaction (all or nothing).
  Future<void> clearAll() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(_table);
    });
    changes.value++;
  }
}
