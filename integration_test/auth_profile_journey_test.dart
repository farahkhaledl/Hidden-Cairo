// Full user journey against a REAL Supabase backend – use a local stack
// (`supabase start`) or an isolated test project, never production.
//
//   flutter test integration_test/auth_profile_journey_test.dart \
//     --dart-define-from-file=.env.test
//
// .env.test must point at the local stack (SUPABASE_URL=http://10.0.2.2:54321
// on the Android emulator) with email confirmations disabled
// (supabase/config.toml → [auth.email] enable_confirmations = false).
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/app.dart';
import 'package:hidden_cairo/controllers/auth_scope.dart';
import 'package:hidden_cairo/core/routing/app_routes.dart';
import 'package:hidden_cairo/services/supabase_service.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<Uint8List> _realPng() async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, 64, 64), Paint()..color = const Color(0xFFD3A363));
  final img = await rec.endRecording().toImage(64, 64);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 20));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final email = 'e2e_${DateTime.now().millisecondsSinceEpoch}@hiddencairo.test';
  const password = 'Sphinx2026!';

  setUpAll(() async => SupabaseService.instance.initialize());

  testWidgets('register → profile → edit → photo → logout → guard → login', (t) async {
    await t.pumpWidget(const HiddenCairoApp());
    await t.pumpAndSettle();

    // 1. Register
    await _tap(t, find.text('Create an account'));
    await t.enterText(find.byKey(const Key('register_name')), 'E2E Explorer');
    await t.enterText(find.byKey(const Key('register_email')), email);
    await t.enterText(find.byKey(const Key('register_password')), password);
    await t.enterText(find.byKey(const Key('register_confirm')), password);
    await _tap(t, find.byKey(const Key('register_submit')));

    // 2–3. Confirmation disabled locally → signed in straight away.
    expect(find.text('My Profile'), findsOneWidget, reason: 'placeholder home links to profile');

    // 4. Open profile – row created by the handle_new_user trigger
    await _tap(t, find.text('My Profile'));
    expect(find.text('E2E Explorer'), findsOneWidget);

    // 5. Edit profile
    await _tap(t, find.text('Edit Profile'));
    await t.enterText(find.byKey(const Key('edit_name')), 'E2E Explorer Updated');
    final username = 'e2e_${DateTime.now().millisecondsSinceEpoch % 100000000}';
    await t.enterText(find.byKey(const Key('edit_username')), username);
    await t.pump(const Duration(seconds: 1));
    await _tap(t, find.byKey(const ValueKey('save')));
    expect(find.text('Profile saved.'), findsOneWidget);

    // 6. Upload a photo (picker UI can't be automated; same controller path)
    final ctx = t.element(find.byType(Scaffold).last);
    await AuthScope.read(ctx).profile.uploadAvatar(await _realPng());
    await t.pumpAndSettle();
    final path = AuthScope.read(ctx).profile.profile!.avatarPath!;
    expect(path, startsWith('${AuthScope.read(ctx).auth.userId}/'));

    // 7. Saved (above). 8. Log out via Settings
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    nav.pushNamed(AppRoutes.settings);
    await t.pumpAndSettle();
    await _tap(t, find.byKey(const Key('settings_logout')));
    await _tap(t, find.text('Log Out').last);
    expect(find.byKey(const Key('login_email')), findsOneWidget);
    expect(Supabase.instance.client.auth.currentSession, isNull);

    // 9. Protected page while signed out → Login
    nav.pushNamed(AppRoutes.profile);
    await t.pumpAndSettle();
    expect(find.text('My Profile'), findsNothing);

    // Security: signed-out client cannot read profiles.
    final anonRows = await Supabase.instance.client.from('profiles').select();
    expect(anonRows, isEmpty);

    // 10. Log in again → lands on the requested profile, data persisted
    await t.enterText(find.byKey(const Key('login_email')).last, email);
    await t.enterText(find.byKey(const Key('login_password')).last, password);
    await _tap(t, find.byKey(const Key('login_submit')).last);
    expect(find.text('E2E Explorer Updated'), findsOneWidget);
    expect(find.text('@$username'), findsWidgets);

    // Cleanup: delete the test account (also exercises the RPC)
    final ctx2 = t.element(find.byType(Scaffold).last);
    await AuthScope.read(ctx2).auth.deleteAccount(password,
        cleanup: AuthScope.read(ctx2).profile.deleteOwnFiles);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('login_email')), findsOneWidget);
  });
}
