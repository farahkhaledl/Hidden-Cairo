import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_button.dart';
import '../../../core/widgets/hc_surfaces.dart';

/// Confirmation state shown after a sign-up or reset email is sent.
/// Resend has a 60 s cooldown to respect Supabase email rate limits.
class EmailSentPanel extends StatefulWidget {
  const EmailSentPanel({
    super.key,
    required this.email,
    required this.message,
    required this.hint,
    required this.onResend,
    required this.primaryLabel,
    required this.onPrimary,
  });

  final String email;
  final String message;
  final String hint;
  final Future<void> Function() onResend;
  final String primaryLabel;
  final VoidCallback onPrimary;

  @override
  State<EmailSentPanel> createState() => _EmailSentPanelState();
}

class _EmailSentPanelState extends State<EmailSentPanel> {
  static const _cooldown = 60;
  int _remaining = _cooldown;
  Timer? _timer;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _remaining = _cooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _remaining--);
      if (_remaining <= 0) t.cancel();
    });
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      await widget.onResend();
      if (!mounted) return;
      HcFeedback.success(context, 'Email sent again.');
      _startTimer();
    } on AuthFailure catch (f) {
      if (mounted) HcFeedback.error(context, f.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: HcColors.goldBorder),
            color: HcColors.plumAccent.withValues(alpha: .35),
          ),
          child: const Icon(
            Icons.mark_email_read_outlined,
            color: HcColors.goldLight,
            size: 30,
          ),
        ),
        const SizedBox(height: HcSpace.md),
        Text(widget.message, textAlign: TextAlign.center, style: HcText.body),
        const SizedBox(height: 4),
        Text(
          widget.email,
          textAlign: TextAlign.center,
          style: HcText.bodyStrong.copyWith(color: HcColors.goldLight),
        ),
        const SizedBox(height: HcSpace.sm),
        Text(widget.hint, textAlign: TextAlign.center, style: HcText.caption),
        const SizedBox(height: HcSpace.lg),
        HcButton(label: widget.primaryLabel, onPressed: widget.onPrimary),
        const SizedBox(height: HcSpace.sm),
        HcButton(
          label: _remaining > 0 ? 'Resend in ${_remaining}s' : 'Resend email',
          variant: HcButtonVariant.outline,
          loading: _sending,
          onPressed: _remaining > 0 ? null : _resend,
        ),
      ],
    );
  }
}
