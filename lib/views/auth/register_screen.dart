import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/auth_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/hc_text_field.dart';
import '../../core/widgets/password_strength_meter.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/email_sent_panel.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shakeKey = GlobalKey<HcShakeState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool _submitting = false;
  bool _submitted = false;
  AuthFailure? _error;
  String? _sentTo; // set when a confirmation email was sent

  bool get _canSubmit =>
      _name.text.trim().isNotEmpty &&
      _email.text.trim().isNotEmpty &&
      _password.text.isNotEmpty &&
      _confirm.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _email, _password, _confirm]) {
      c.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) {
      _shakeKey.currentState?.shake();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      final result = await AuthScope.read(context).auth.signUp(
        fullName: _name.text,
        email: _email.text,
        password: _password.text,
      );
      TextInput.finishAutofillContext();
      if (!mounted) return;
      if (result.needsEmailConfirmation) {
        setState(() => _sentTo = Validators.normaliseEmail(_email.text));
      }
      // Otherwise a session exists and AuthGate navigates to home.
    } on AuthFailure catch (f) {
      if (!mounted) return;
      setState(() => _error = f);
      _shakeKey.currentState?.shake();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sent = _sentTo != null;
    return AuthScaffold(
      showBack: true,
      title: sent ? 'Check your inbox' : 'Begin your journey',
      subtitle:
          sent
              ? 'One last step before the city opens its secrets.'
              : 'Create an account to save discoveries, quests and memories.',
      footer:
          sent
              ? null
              : AuthSwitchLink(
                prompt: 'Already exploring?',
                action: 'Log in',
                onTap: () => Navigator.of(context).maybePop(),
              ),
      child: AnimatedSwitcher(
        duration: HcMotion.of(context, HcMotion.medium),
        child:
            sent
                ? EmailSentPanel(
                  key: const ValueKey('sent'),
                  email: _sentTo!,
                  message: 'We sent a confirmation link to',
                  hint:
                      'Open it on this phone to activate your account, then log in.',
                  onResend:
                      () => AuthScope.read(
                        context,
                      ).auth.resendConfirmation(_sentTo!),
                  primaryLabel: 'Back to Log In',
                  onPrimary: () => Navigator.of(context).maybePop(),
                )
                : HcShake(key: _shakeKey, child: _form()),
      ),
    );
  }

  Widget _form() {
    return AutofillGroup(
      child: Form(
        key: _formKey,
        autovalidateMode:
            _submitted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSize(
              duration: HcMotion.of(context, HcMotion.medium),
              child:
                  _error == null
                      ? const SizedBox.shrink()
                      : Padding(
                        padding: const EdgeInsets.only(bottom: HcSpace.md),
                        child: HcInlineMessage(message: _error!.message),
                      ),
            ),
            HcTextField(
              fieldKey: const Key('register_name'),
              controller: _name,
              label: 'Full name',
              icon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              maxLength: Validators.nameMax,
              validator: Validators.fullName,
              enabled: !_submitting,
              onFieldSubmitted: (_) => _emailFocus.requestFocus(),
            ),
            const SizedBox(height: HcSpace.md),
            HcTextField(
              fieldKey: const Key('register_email'),
              controller: _email,
              focusNode: _emailFocus,
              label: 'Email',
              hint: 'name@example.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
              enabled: !_submitting,
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
            ),
            const SizedBox(height: HcSpace.md),
            HcTextField(
              fieldKey: const Key('register_password'),
              controller: _password,
              focusNode: _passwordFocus,
              label: 'Password',
              icon: Icons.lock_outline_rounded,
              obscurable: true,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              maxLength: Validators.passwordMax,
              validator: Validators.newPassword,
              enabled: !_submitting,
              onFieldSubmitted: (_) => _confirmFocus.requestFocus(),
            ),
            const SizedBox(height: HcSpace.sm),
            PasswordStrengthMeter(password: _password.text),
            const SizedBox(height: HcSpace.md),
            HcTextField(
              fieldKey: const Key('register_confirm'),
              controller: _confirm,
              focusNode: _confirmFocus,
              label: 'Confirm password',
              icon: Icons.lock_reset_rounded,
              obscurable: true,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              validator: (v) => Validators.confirmPassword(v, _password.text),
              enabled: !_submitting,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: HcSpace.lg),
            HcButton(
              key: const Key('register_submit'),
              label: 'Create Account',
              trailingArrow: true,
              loading: _submitting,
              onPressed: _canSubmit ? _submit : null,
            ),
          ],
        ),
      ),
    );
  }
}
