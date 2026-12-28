import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/models/planned_visit.dart';
import 'package:hidden_cairo/repositories/sandbox_gamification_store.dart';
import 'package:hidden_cairo/services/local_database.dart';
import 'package:hidden_cairo/views/gamification/explorer_dashboard_screen.dart';
import 'package:hidden_cairo/views/planner/planned_visits_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/gamification_widget_harness.dart';
import '../helpers/test_app.dart';

void main() {
  final db = LocalDatabase.instance;

  setUpAll(() {
    sqfliteFfiInit();
    // No isolate, own folder: works inside widget tests and cannot clash
    // with local_database_test.dart, which uses the real file.
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets('dashboard shows the next planned visit and stays up to date', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.runAsync(() async {
      await databaseFactory.setDatabasesPath(
        '.dart_tool/dashboard_planned_visits_test',
      );
      await db.clearAll();
    });
    final h = GamificationWidgetHarness(
      store: SandboxGamificationStore(seedDemoUser: true),
    );
    addTearDown(h.dispose);
    await h.gamificationController.load();

    // Real SQLite needs real time, so let it finish and then redraw.
    Future<void> settle() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(h.mount(const ExplorerDashboardScreen()));
    await settle();
    await tester.scrollUntilVisible(
      find.text('Planned Visits'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No visits planned yet'), findsOneWidget);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    PlannedVisit visit(String id, String name, int days) => PlannedVisit(
      locationId: id,
      locationName: name,
      visitDate: today.add(Duration(days: days)),
    );
    await tester.runAsync(() async {
      await db.saveVisit(visit('old', 'Old Visit', -3));
      await db.saveVisit(visit('citadel', 'Citadel', 5));
    });
    await settle();
    expect(find.text('Planned Visits (2)'), findsOneWidget);
    expect(find.textContaining('Next: Citadel'), findsOneWidget);

    await tester.tap(find.text('Planned Visits (2)'));
    await settle();
    expect(find.byType(PlannedVisitsScreen), findsOneWidget);
    expect(find.text('Citadel'), findsOneWidget);

    await tester.runAsync(db.clearAll);
    Navigator.of(tester.element(find.byType(PlannedVisitsScreen))).pop();
    await settle();
    expect(find.text('No visits planned yet'), findsOneWidget);
  });
}
