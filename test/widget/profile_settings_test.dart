import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/controllers/auth_controller.dart';
import 'package:hidden_cairo/core/errors/app_exception.dart';
import 'package:hidden_cairo/core/widgets/hc_button.dart';
import 'package:hidden_cairo/views/profile/edit_profile_screen.dart';
import 'package:hidden_cairo/views/profile/profile_extensions.dart';
import 'package:hidden_cairo/views/profile/profile_screen.dart';
import 'package:hidden_cairo/views/settings/settings_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  late TestHarness h;
  tearDown(() => h.dispose());

  group('Profile', () {
    testWidgets('shows identity and account info from Supabase data', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.screen(const ProfileScreen()));
      await t.pumpAndSettle();

      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Malak Hassan'), findsOneWidget);
      expect(find.text('@malak_explorer'), findsWidgets);
      expect(find.text(testEmail), findsOneWidget);
      expect(find.text('March 2026'), findsOneWidget);
      expect(find.text('MH'), findsOneWidget); // default avatar initials
    });

    testWidgets('never shows XP/badges/collections unless a module registers them', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.screen(const ProfileScreen()));
      await t.pumpAndSettle();
      expect(find.textContaining('XP'), findsNothing);

      ProfileExtensions.register(ProfileSlot.header,
          id: 'test.level', builder: (_, p) => Text('Lv. 13 for ${p.id.substring(0, 4)}'));
      await t.pumpWidget(h.screen(const ProfileScreen(key: ValueKey('again'))));
      await t.pumpAndSettle();
      expect(find.text('Lv. 13 for 1111'), findsOneWidget);
    });

    testWidgets('missing name shows a completion prompt', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await h.profileController.load(); // let the automatic initial load finish
      h.repo.row = {...h.repo.row, 'full_name': null, 'username': null};
      await h.profileController.load();
      await t.pumpWidget(h.screen(const ProfileScreen()));
      await t.pumpAndSettle();
      expect(find.text('Complete your profile'), findsOneWidget);
      expect(find.text('malak'), findsOneWidget); // email local part fallback
    });

    testWidgets('load error offers retry', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      h.repo.failNext = AuthFailure(AuthFailureKind.network);
      await h.authController.signIn(testEmail, testPassword);
      await t.pumpWidget(h.screen(const ProfileScreen()));
      await t.pumpAndSettle();
      expect(find.text('Couldn’t load your profile'), findsOneWidget);

      await t.tap(find.text('Try Again'));
      await t.pumpAndSettle();
      expect(find.text('Malak Hassan'), findsOneWidget);
    });
  });

  group('Edit profile', () {
    testWidgets('save is disabled until something changes, then saves', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.screen(EditProfileScreen(picker: FakeImagePicker(null))));
      await t.pumpAndSettle();

      HcButton save() => t.widget<HcButton>(find.byKey(const ValueKey('save')));
      expect(save().onPressed, isNull);

      await t.enterText(find.byKey(const Key('edit_name')), 'Malak H. Hassan');
      await t.pump();
      expect(save().onPressed, isNotNull);

      await t.ensureVisible(find.byKey(const ValueKey('save')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('save')));
      await t.pumpAndSettle();
      expect(h.repo.row['full_name'], 'Malak H. Hassan');
      expect(find.text('Saved'), findsWidgets);
    });

    testWidgets('invalid name is blocked client-side', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.screen(EditProfileScreen(picker: FakeImagePicker(null))));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('edit_name')), 'R2D2');
      await t.pumpAndSettle();
      expect(find.textContaining('letters'), findsOneWidget);
      expect(h.repo.updateCalls, 0);
    });

    testWidgets('taken username is flagged live', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.screen(EditProfileScreen(picker: FakeImagePicker(null))));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('edit_username')), 'taken_name');
      await t.pump(const Duration(milliseconds: 500)); // debounce
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
    });

    testWidgets('unsaved changes ask before leaving', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.screen(Builder(
        builder: (c) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(
                builder: (_) => EditProfileScreen(picker: FakeImagePicker(null)))),
            child: const Text('open'),
          ),
        ),
      )));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('edit_name')), 'Someone Else');
      await t.pump();

      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await t.tap(find.text('Keep editing'));
      await t.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);

      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.text('Discard'));
      await t.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsNothing);
      expect(h.repo.updateCalls, 0);
    });

    testWidgets('photo: pick → preview → upload → stored in own folder', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.screen(EditProfileScreen(picker: FakeImagePicker(fakePng()))));
      await t.pumpAndSettle();

      await t.tap(find.byTooltip('Change profile photo'));
      await t.pumpAndSettle();
      await t.tap(find.text('Choose from gallery'));
      await t.pumpAndSettle();
      expect(find.text('Looking good?'), findsOneWidget);
      await t.tap(find.text('Use Photo'));
      await t.pumpAndSettle();

      expect(h.storage.objects.keys.single, startsWith('$testUserId/'));
      expect(h.repo.row['avatar_path'], h.storage.objects.keys.single);
      expect(find.text('Photo updated.'), findsOneWidget);
    });

    testWidgets('photo: invalid file is rejected before preview/upload', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.screen(EditProfileScreen(picker: FakeImagePicker(fakePng(size: 8)))));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Change profile photo'));
      await t.pumpAndSettle();
      await t.tap(find.text('Choose from gallery'));
      await t.pumpAndSettle();
      expect(find.text('Looking good?'), findsNothing);
      expect(find.textContaining('JPG, PNG or WebP image'), findsOneWidget);
      expect(h.storage.objects, isEmpty);
    });
  });

  group('Settings', () {
    testWidgets('lists real actions only and logs out after confirmation', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.app(home: (_) => const SettingsScreen()));
      await t.pumpAndSettle();

      for (final label in ['Edit profile', 'Profile photo', 'Email address', 'Change password', 'Reduce motion']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }

      await t.ensureVisible(find.byKey(const Key('settings_logout')));
      await t.pump();
      await t.tap(find.byKey(const Key('settings_logout')));
      await t.pumpAndSettle();
      expect(find.text('Log out?'), findsOneWidget);
      await t.tap(find.widgetWithText(HcButton, 'Log Out').last);
      await t.pumpAndSettle();

      expect(h.auth.signOutCalls, 1);
      expect(h.authController.status, AuthStatus.signedOut);
      expect(find.byKey(const Key('login_email')), findsOneWidget);
    });

    testWidgets('reduce-motion toggle persists to the profile', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.screen(const SettingsScreen()));
      await t.pumpAndSettle();
      await t.tap(find.text('Reduce motion'));
      await t.pumpAndSettle();
      expect(h.repo.row['reduce_motion'], isTrue);
    });

    testWidgets('delete account needs DELETE + password; wrong password keeps the account', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.app(home: (_) => const SettingsScreen()));
      await t.pumpAndSettle();

      await t.ensureVisible(find.byKey(const Key('settings_delete')));
      await t.pump();
      await t.tap(find.byKey(const Key('settings_delete')));
      await t.pumpAndSettle();

      HcButton submit() => t.widget<HcButton>(find.byKey(const Key('delete_submit')));
      expect(submit().onPressed, isNull);
      await t.enterText(find.byKey(const Key('delete_confirm')), 'DELETE');
      await t.enterText(find.byKey(const Key('delete_password')), 'wrong');
      await t.pump();
      expect(submit().onPressed, isNotNull);

      await t.ensureVisible(find.byKey(const Key('delete_submit')));
      await t.pump();
      await t.tap(find.byKey(const Key('delete_submit')));
      await t.pumpAndSettle();
      expect(find.textContaining('not deleted'), findsOneWidget);
      expect(h.auth.deleteCalls, 0);

      await t.enterText(find.byKey(const Key('delete_password')), testPassword);
      await t.pump();
      await t.tap(find.byKey(const Key('delete_submit')));
      await t.pumpAndSettle();
      expect(h.auth.deleteCalls, 1);
      expect(find.byKey(const Key('login_email')), findsOneWidget);
      expect(find.text('Your account has been deleted.'), findsOneWidget);
    });
  });
}
