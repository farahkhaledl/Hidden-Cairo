import 'package:flutter/material.dart';

import '../../../controllers/auth_scope.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/hc_button.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../core/widgets/hc_text_field.dart';
import 'settings_sheet.dart';

/// Email change follows Supabase's verification flow: the address changes
/// only after the user opens the confirmation link (with "Secure email
/// change" on, links go to both the old and the new address).
Future<void> showChangeEmailSheet(BuildContext context) async {
  final sentTo = await showSettingsSheet<String>(
    context,
    title: 'Change email',
    description:
        'We’ll send a confirmation link. Your email changes only after you confirm it.',
    builder: (_) => const _ChangeEmailForm(),
  );
  if (sentTo != null && context.mounted) {
    HcFeedback.success(context, 'Confirmation sent to $sentTo.');
  }
}

class _ChangeEmailForm extends StatefulWidget {
  const _ChangeEmailForm();

  @override
  State<_ChangeEmailForm> createState() => _ChangeEmailFormState();
}

class _ChangeEmailFormState extends State<_ChangeEmailForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthScope.read(context).auth.requestEmailChange(_email.text);
      if (mounted) {
        Navigator.of(context).pop(Validators.normaliseEmail(_email.text));
      }
    } on AuthFailure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = context.auth.user?.email ?? '';
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            HcInlineMessage(message: _error!),
            const SizedBox(height: HcSpace.md),
          ],
          HcInlineMessage(
            message: 'Current: $current',
            kind: HcFeedbackKind.info,
          ),
          const SizedBox(height: HcSpace.md),
          HcTextField(
            controller: _email,
            label: 'New email',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.send,
            validator: Validators.email,
            enabled: !_busy,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: HcSpace.lg),
          HcButton(
            label: 'Send Confirmation',
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
