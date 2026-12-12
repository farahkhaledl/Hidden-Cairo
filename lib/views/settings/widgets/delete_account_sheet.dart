import 'package:flutter/material.dart';

import '../../../controllers/auth_scope.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_button.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../core/widgets/hc_text_field.dart';
import 'settings_sheet.dart';

/// Account deletion with three safeguards:
///  1. explicit description of what is lost,
///  2. typing DELETE,
///  3. re-entering the password (verified server-side before deletion).
Future<void> showDeleteAccountSheet(
  BuildContext context,
) => showSettingsSheet<void>(
  context,
  title: 'Delete your account?',
  description:
      'This permanently removes your Hidden Cairo account, profile and photo. '
      'It can’t be undone.',
  builder: (_) => const _DeleteAccountForm(),
);

class _DeleteAccountForm extends StatefulWidget {
  const _DeleteAccountForm();

  @override
  State<_DeleteAccountForm> createState() => _DeleteAccountFormState();
}

class _DeleteAccountFormState extends State<_DeleteAccountForm> {
  final _confirmText = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  bool get _armed =>
      _confirmText.text.trim() == 'DELETE' && _password.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _confirmText.addListener(() => setState(() {}));
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _confirmText.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy || !_armed) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final scope = AuthScope.read(context);
    // The app-level messenger outlives this sheet, which AuthGate closes as
    // soon as the account is gone.
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await scope.auth.deleteAccount(
        _password.text,
        cleanup: scope.profile.deleteOwnFiles,
      );
      // AuthGate clears the stack (including this sheet) and shows Login.
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result.filesRemoved
                ? 'Your account has been deleted.'
                : 'Your account has been deleted, but some profile-photo files '
                    'could not be removed automatically. Contact the Hidden Cairo '
                    'team if you want them erased.',
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    } on AuthFailure catch (f) {
      if (!mounted) return;
      setState(
        () =>
            _error =
                f.kind == AuthFailureKind.invalidCredentials
                    ? 'Incorrect password. Your account was not deleted.'
                    : '${f.message} Your account was not deleted.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          HcInlineMessage(message: _error!),
          const SizedBox(height: HcSpace.md),
        ],
        Text.rich(
          TextSpan(
            style: HcText.body,
            children: [
              const TextSpan(text: 'Type '),
              TextSpan(
                text: 'DELETE',
                style: HcText.bodyStrong.copyWith(color: HcColors.error),
              ),
              const TextSpan(text: ' to confirm.'),
            ],
          ),
        ),
        const SizedBox(height: HcSpace.sm),
        HcTextField(
          fieldKey: const Key('delete_confirm'),
          controller: _confirmText,
          label: 'Confirmation',
          icon: Icons.warning_amber_rounded,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.next,
          enabled: !_busy,
        ),
        const SizedBox(height: HcSpace.md),
        HcTextField(
          fieldKey: const Key('delete_password'),
          controller: _password,
          label: 'Your password',
          icon: Icons.lock_outline_rounded,
          obscurable: true,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          enabled: !_busy,
        ),
        const SizedBox(height: HcSpace.lg),
        HcButton(
          key: const Key('delete_submit'),
          label: 'Permanently Delete',
          icon: Icons.delete_forever_outlined,
          variant: HcButtonVariant.danger,
          loading: _busy,
          onPressed: _armed ? _delete : null,
        ),
        const SizedBox(height: HcSpace.sm),
        HcButton(
          label: 'Keep My Account',
          variant: HcButtonVariant.outline,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
