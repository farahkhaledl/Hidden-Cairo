import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/auth_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/hc_text_field.dart';
import 'widgets/auth_scaffold.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shakeKey = GlobalKey<HcShakeState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _submitting = false;
  bool _submitted = false;
  AuthFailure? _error;

  /// Submit stays disabled until both fields have content.
  bool get _canSubmit =>
      _email.text.trim().isNotEmpty && _password.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _email.addListener(_refresh);
    _password.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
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
      await AuthScope.read(context).auth.signIn(_email.text, _password.text);
      TextInput.finishAutofillContext(); // let the OS offer to save credentials
      // Navigation is handled by AuthGate reacting to the new auth state.
    } on AuthFailure catch (f) {
      if (!mounted) return;
      setState(() => _error = f);
      _shakeKey.currentState?.shake();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resend() async {
    try {
      await AuthScope.read(context).auth.resendConfirmation(_email.text);
      if (mounted) {
        HcFeedback.success(
          context,
          'Confirmation email sent. Check your inbox.',
        );
      }
    } on AuthFailure catch (f) {
      if (mounted) HcFeedback.error(context, f.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBrand: true,
      title: 'Welcome back, explorer',
      subtitle: 'Log in to continue your discoveries.',
      footer: AuthSwitchLink(
        prompt: 'New to Hidden Cairo?',
        action: 'Create an account',
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.register),
      ),
      child: HcShake(
        key: _shakeKey,
        child: AutofillGroup(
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                HcInlineMessage(message: _error!.message),
                                if (_error!.kind ==
                                    AuthFailureKind.emailNotConfirmed)
                                  TextButton(
                                    onPressed: _resend,
                                    child: const Text(
                                      'Resend confirmation email',
                                    ),
                                  ),
                              ],
                            ),
                          ),
                ),
                HcTextField(
                  fieldKey: const Key('login_email'),
                  controller: _email,
                  label: 'Email',
                  hint: 'name@example.com',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [
                    AutofillHints.email,
                    AutofillHints.username,
                  ],
                  validator: Validators.email,
                  enabled: !_submitting,
                  onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                ),
                const SizedBox(height: HcSpace.md),
                HcTextField(
                  fieldKey: const Key('login_password'),
                  controller: _password,
                  focusNode: _passwordFocus,
                  label: 'Password',
                  icon: Icons.lock_outline_rounded,
                  obscurable: true,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  validator: Validators.loginPassword,
                  enabled: !_submitting,
                  onFieldSubmitted: (_) => _submit(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed:
                        _submitting
                            ? null
                            : () => Navigator.of(context).pushNamed(
                              AppRoutes.forgotPassword,
                              arguments: _email.text.trim(),
                            ),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: HcSpace.sm),
                HcButton(
                  key: const Key('login_submit'),
                  label: 'Log In',
                  trailingArrow: true,
                  loading: _submitting,
                  onPressed: _canSubmit ? _submit : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
