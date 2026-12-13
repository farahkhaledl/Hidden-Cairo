import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../controllers/auth_scope.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/hc_button.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../core/widgets/hc_text_field.dart';
import '../../../core/widgets/password_strength_meter.dart';
import 'settings_sheet.dart';

Future<void> showChangePasswordSheet(BuildContext context) async {
  final changed = await showSettingsSheet<bool>(
    context,
    title: 'Change password',
    description: 'For your security, confirm your current password first.',
    builder: (_) => const _ChangePasswordForm(),
  );
  if (changed == true && context.mounted) {
    HcFeedback.success(context, 'Password changed.');
  }
}

class _ChangePasswordForm extends StatefulWidget {
  const _ChangePasswordForm();

  @override
  State<_ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends State<_ChangePasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _next.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthScope.read(
        context,
      ).auth.changePassword(current: _current.text, next: _next.text);
      TextInput.finishAutofillContext();
      if (mounted) Navigator.of(context).pop(true);
    } on AuthFailure catch (f) {
      if (!mounted) return;
      setState(
        () =>
            _error =
                f.kind == AuthFailureKind.invalidCredentials
                    ? 'Your current password is incorrect.'
                    : f.message,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              HcInlineMessage(message: _error!),
              const SizedBox(height: HcSpace.md),
            ],
            HcTextField(
              controller: _current,
              label: 'Current password',
              icon: Icons.lock_outline_rounded,
              obscurable: true,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.next,
              validator: Validators.loginPassword,
              enabled: !_busy,
            ),
            const SizedBox(height: HcSpace.md),
            HcTextField(
              controller: _next,
              label: 'New password',
              icon: Icons.lock_reset_rounded,
              obscurable: true,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.next,
              maxLength: Validators.passwordMax,
              validator: (v) {
                final e = Validators.newPassword(v);
                if (e != null) return e;
                if (v == _current.text) {
                  return 'Choose a password different from your current one.';
                }
                return null;
              },
              enabled: !_busy,
            ),
            const SizedBox(height: HcSpace.sm),
            PasswordStrengthMeter(password: _next.text),
            const SizedBox(height: HcSpace.md),
            HcTextField(
              controller: _confirm,
              label: 'Confirm new password',
              icon: Icons.lock_reset_rounded,
              obscurable: true,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              validator: (v) => Validators.confirmPassword(v, _next.text),
              enabled: !_busy,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: HcSpace.lg),
            HcButton(
              label: 'Update Password',
              loading: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
