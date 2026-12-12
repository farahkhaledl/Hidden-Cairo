import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/auth_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/hc_text_field.dart';
import '../../core/widgets/password_strength_meter.dart';
import 'widgets/auth_scaffold.dart';

/// Shown by AuthGate when the user opens a password-reset link
/// (Supabase `passwordRecovery` event). Saving signs them in normally.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shakeKey = GlobalKey<HcShakeState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitting = false;
  bool _submitted = false;
  AuthFailure? _error;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
    _confirm.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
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
    setState(() => _submitting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AuthScope.read(context).auth.completePasswordReset(_password.text);
      TextInput.finishAutofillContext();
      messenger.showSnackBar(
        const SnackBar(content: Text('Password updated. Welcome back!')),
      );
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
    return AuthScaffold(
      showBack: true,
      onBack: () {
        final auth = AuthScope.read(context).auth;
        if (auth.status == AuthStatus.passwordRecovery) {
          auth.cancelPasswordReset(); // leave the recovery session
        } else {
          Navigator.of(context).maybePop(); // opened directly: just go back
        }
      },
      title: 'Set a new password',
      subtitle: 'Choose a strong password you haven’t used before.',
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
                if (_error != null) ...[
                  HcInlineMessage(message: _error!.message),
                  const SizedBox(height: HcSpace.md),
                ],
                HcTextField(
                  fieldKey: const Key('reset_password'),
                  controller: _password,
                  label: 'New password',
                  icon: Icons.lock_outline_rounded,
                  obscurable: true,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  maxLength: Validators.passwordMax,
                  validator: Validators.newPassword,
                  enabled: !_submitting,
                ),
                const SizedBox(height: HcSpace.sm),
                PasswordStrengthMeter(password: _password.text),
                const SizedBox(height: HcSpace.md),
                HcTextField(
                  fieldKey: const Key('reset_confirm'),
                  controller: _confirm,
                  label: 'Confirm new password',
                  icon: Icons.lock_reset_rounded,
                  obscurable: true,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  validator:
                      (v) => Validators.confirmPassword(v, _password.text),
                  enabled: !_submitting,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: HcSpace.lg),
                HcButton(
                  label: 'Save Password',
                  loading: _submitting,
                  onPressed:
                      _password.text.isEmpty || _confirm.text.isEmpty
                          ? null
                          : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
