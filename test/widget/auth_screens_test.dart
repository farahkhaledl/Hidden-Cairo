import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/controllers/auth_controller.dart';
import 'package:hidden_cairo/core/errors/app_exception.dart';
import 'package:hidden_cairo/core/widgets/hc_button.dart';
import 'package:hidden_cairo/models/auth_event.dart';
import 'package:hidden_cairo/views/auth/forgot_password_screen.dart';
import 'package:hidden_cairo/views/auth/register_screen.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
}

bool isEnabled(WidgetTester t, String key) =>
    t.widget<HcButton>(find.byKey(Key(key))).onPressed != null;

void main() {
  late TestHarness h;
  tearDown(() => h.dispose());

  group('Login', () {
    testWidgets('renders branding and fields; submit disabled until filled', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();

      expect(find.text('Hidden\nCairo'), findsOneWidget);
      expect(find.byKey(const Key('login_email')), findsOneWidget);
      expect(find.byKey(const Key('login_password')), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(isEnabled(t, 'login_submit'), isFalse);

      await t.enterText(find.byKey(const Key('login_email')), testEmail);
      await t.enterText(find.byKey(const Key('login_password')), 'x');
      await t.pump();
      expect(isEnabled(t, 'login_submit'), isTrue);
    });

    testWidgets('invalid email shows a validation error and sends nothing', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();

      await t.enterText(find.byKey(const Key('login_email')), 'not-an-email');
      await t.enterText(find.byKey(const Key('login_password')), 'whatever');
      await tapKey(t, 'login_submit');
      await t.pumpAndSettle();

      expect(find.textContaining('valid email'), findsOneWidget);
      expect(h.auth.signInCalls, 0);
    });

    testWidgets('wrong password shows a friendly inline error', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();

      await t.enterText(find.byKey(const Key('login_email')), testEmail);
      await t.enterText(find.byKey(const Key('login_password')), 'WrongPass1');
      await tapKey(t, 'login_submit');
      await t.pumpAndSettle();

      expect(find.text(AuthFailure(AuthFailureKind.invalidCredentials).message), findsOneWidget);
      expect(h.authController.status, AuthStatus.signedOut);
    });

    testWidgets('loading state blocks duplicate submissions', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      h.auth.gate = Completer<void>();
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();

      await t.enterText(find.byKey(const Key('login_email')), testEmail);
      await t.enterText(find.byKey(const Key('login_password')), testPassword);
      await tapKey(t, 'login_submit');
      await t.pump();
      expect(t.widget<HcButton>(find.byKey(const Key('login_submit'))).loading, isTrue);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await t.tap(find.byKey(const Key('login_submit')));
      await t.pump();
      expect(h.auth.signInCalls, 1);

      h.auth.gate!.complete();
      await t.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('email-not-confirmed offers to resend', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      h.auth.failNext = AuthFailure(AuthFailureKind.emailNotConfirmed);
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();

      await t.enterText(find.byKey(const Key('login_email')), testEmail);
      await t.enterText(find.byKey(const Key('login_password')), testPassword);
      await tapKey(t, 'login_submit');
      await t.pumpAndSettle();
      expect(find.text('Resend confirmation email'), findsOneWidget);
    });

    testWidgets('navigates to Register and Forgot Password (email carried over)', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();

      await t.enterText(find.byKey(const Key('login_email')), testEmail);
      await t.ensureVisible(find.text('Forgot password?'));
      await t.tap(find.text('Forgot password?'));
      await t.pumpAndSettle();
      expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      expect(find.text(testEmail), findsOneWidget);

      await t.pageBack();
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Create an account'));
      await t.tap(find.text('Create an account'));
      await t.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
    });
  });

  group('Register', () {
    Future<void> fill(WidgetTester t, {String confirm = testPassword}) async {
      await t.enterText(find.byKey(const Key('register_name')), 'Malak Hassan');
      await t.enterText(find.byKey(const Key('register_email')), testEmail);
      await t.enterText(find.byKey(const Key('register_password')), testPassword);
      await t.enterText(find.byKey(const Key('register_confirm')), confirm);
      await t.pump();
    }

    testWidgets('shows live password strength and rule checklist', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.screen(const RegisterScreen()));
      await t.pumpAndSettle();

      await t.enterText(find.byKey(const Key('register_password')), 'abc');
      await t.pumpAndSettle();
      expect(find.text('Weak'), findsOneWidget);
      await t.enterText(find.byKey(const Key('register_password')), 'Sphinx-Of-Giza#2026');
      await t.pumpAndSettle();
      expect(find.text('Strong'), findsOneWidget);
      expect(find.text('8+ characters'), findsOneWidget);
    });

    testWidgets('mismatched confirmation is rejected', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.screen(const RegisterScreen()));
      await t.pumpAndSettle();
      await fill(t, confirm: 'Different1');
      await tapKey(t, 'register_submit');
      await t.pumpAndSettle();
      expect(find.textContaining('match'), findsOneWidget);
      expect(h.auth.signUpCalls, 0);
    });

    testWidgets('with email confirmation: shows "check your inbox" state', (t) async {
      usePhoneSize(t);
      h = TestHarness(confirmEmail: true);
      await t.pumpWidget(h.screen(const RegisterScreen()));
      await t.pumpAndSettle();
      await fill(t);
      await tapKey(t, 'register_submit');
      await t.pumpAndSettle();
      expect(h.auth.signUpCalls, 1);
      expect(find.text('Check your inbox'), findsOneWidget);
      expect(find.text(testEmail), findsOneWidget);
      expect(find.textContaining('Resend in'), findsOneWidget); // cooldown
    });

    testWidgets('existing email shows a clear error', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      h.auth.failNext = AuthFailure(AuthFailureKind.emailAlreadyRegistered);
      await t.pumpWidget(h.screen(const RegisterScreen()));
      await t.pumpAndSettle();
      await fill(t);
      await tapKey(t, 'register_submit');
      await t.pumpAndSettle();
      expect(find.textContaining('already exists'), findsOneWidget);
    });
  });

  group('Forgot password', () {
    testWidgets('validates, sends, and shows the same confirmation for any email', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.screen(const ForgotPasswordScreen()));
      await t.pumpAndSettle();
      expect(isEnabled(t, 'forgot_submit'), isFalse);

      await t.enterText(find.byKey(const Key('forgot_email')), 'bad');
      await tapKey(t, 'forgot_submit');
      await t.pumpAndSettle();
      expect(find.textContaining('valid email'), findsOneWidget);
      expect(h.auth.resetCalls, 0);

      await t.enterText(find.byKey(const Key('forgot_email')), 'anyone@example.com');
      await tapKey(t, 'forgot_submit');
      await t.pumpAndSettle();
      expect(h.auth.resetCalls, 1);
      expect(find.text('Check your inbox'), findsOneWidget);
      expect(find.textContaining('If an account exists'), findsOneWidget);
    });
  });

  group('AuthGate', () {
    testWidgets('password-reset link opens Reset Password; saving signs in', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();

      h.auth.emit(AuthEventType.passwordRecovery, testUser());
      await t.pumpAndSettle();
      expect(find.text('Set a new password'), findsOneWidget);

      await t.enterText(find.byKey(const Key('reset_password')), 'NewSphinx2027');
      await t.enterText(find.byKey(const Key('reset_confirm')), 'NewSphinx2027');
      await t.pump();
      await t.ensureVisible(find.text('Save Password'));
      await t.tap(find.text('Save Password'));
      await t.pumpAndSettle();
      expect(h.auth.lastPasswordSet, 'NewSphinx2027');
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('opening /reset-password directly shows Forgot Password, not the reset form', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();

      t.state<NavigatorState>(find.byType(Navigator).first).pushNamed('/reset-password');
      await t.pumpAndSettle();
      expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      expect(find.text('Set a new password'), findsNothing);
    });

    testWidgets('invalid/expired email link while signed out: Login + one explanatory message', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();
      const msg = 'That link is invalid or has expired. Please request a new one.';

      h.auth.emitError(AuthFailure(AuthFailureKind.sessionExpired));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('login_email')), findsOneWidget);
      expect(find.text(msg), findsOneWidget);

      // Consumed once: after the snackbar closes, later auth changes don't repeat it.
      expect(h.authController.takeLinkError(), isNull);
      await t.pump(const Duration(seconds: 10));
      await t.pumpAndSettle();
      h.auth.emit(AuthEventType.signedOut);
      await t.pumpAndSettle();
      expect(find.text(msg), findsNothing);
    });

    testWidgets('protected route while signed out → Login, then lands on it after login', (t) async {
      usePhoneSize(t);
      h = TestHarness();
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();

      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      nav.pushNamed('/settings');
      await t.pumpAndSettle();
      expect(find.text('Settings'), findsNothing);
      expect(find.byKey(const Key('login_email')), findsWidgets);

      await t.enterText(find.byKey(const Key('login_email')).last, testEmail);
      await t.enterText(find.byKey(const Key('login_password')).last, testPassword);
      await t.pump();
      final submit = find.byKey(const Key('login_submit')).last;
      await t.ensureVisible(submit);
      await t.pumpAndSettle();
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('session expiry anywhere returns to Login and clears the stack', (t) async {
      usePhoneSize(t);
      h = TestHarness(signedIn: true);
      await t.pumpWidget(h.app());
      await t.pumpAndSettle();
      t.state<NavigatorState>(find.byType(Navigator).first).pushNamed('/profile');
      await t.pumpAndSettle();
      expect(find.text('My Profile'), findsOneWidget);

      h.auth.emit(AuthEventType.signedOut);
      await t.pumpAndSettle();
      expect(find.text('My Profile'), findsNothing);
      expect(find.byKey(const Key('login_email')), findsOneWidget);
    });
  });
}
