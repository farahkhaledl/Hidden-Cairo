import 'package:flutter/material.dart';

import '../../controllers/auth_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/hc_text_field.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/email_sent_panel.dart';

/// Requests a password-reset email.
///
/// The confirmation is identical whether or not the address has an account,
/// so the screen can't be used to discover registered emails.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});
  final String? initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shakeKey = GlobalKey<HcShakeState>();
  late final _email = TextEditingController(text: widget.initialEmail ?? '');
  bool _submitting = false;
  bool _submitted = false;
  String? _sentTo;
  AuthFailure? _error;

  @override
  void initState() {
    super.initState();
    _email.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _email.dispose();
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
      await AuthScope.read(context).auth.sendPasswordReset(_email.text);
      if (mounted) {
        setState(() => _sentTo = Validators.normaliseEmail(_email.text));
      }
    } on AuthFailure catch (f) {
      if (mounted) setState(() => _error = f);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sent = _sentTo != null;
    return AuthScaffold(
      showBack: true,
      title: sent ? 'Check your inbox' : 'Forgot your password?',
      subtitle:
          sent
              ? 'If an account exists for this email, a reset link is on its way.'
              : 'Enter the email you registered with and we’ll send you a secure link to set a new password.',
      child: AnimatedSwitcher(
        duration: HcMotion.of(context, HcMotion.medium),
        child:
            sent
                ? EmailSentPanel(
                  key: const ValueKey('sent'),
                  email: _sentTo!,
                  message: 'Reset instructions were sent to',
                  hint:
                      'Open the link on this phone. It expires after a short time.',
                  onResend:
                      () => AuthScope.read(
                        context,
                      ).auth.sendPasswordReset(_sentTo!),
                  primaryLabel: 'Back to Log In',
                  onPrimary: () => Navigator.of(context).maybePop(),
                )
                : HcShake(
                  key: _shakeKey,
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
                          fieldKey: const Key('forgot_email'),
                          controller: _email,
                          label: 'Email',
                          hint: 'name@example.com',
                          icon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.send,
                          autofillHints: const [AutofillHints.email],
                          validator: Validators.email,
                          enabled: !_submitting,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: HcSpace.lg),
                        HcButton(
                          key: const Key('forgot_submit'),
                          label: 'Send Reset Link',
                          icon: Icons.send_rounded,
                          loading: _submitting,
                          onPressed:
                              _email.text.trim().isEmpty ? null : _submit,
                        ),
                      ],
                    ),
                  ),
                ),
      ),
    );
  }
}
