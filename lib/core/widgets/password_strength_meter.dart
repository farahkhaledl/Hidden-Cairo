import 'package:flutter/material.dart';

import '../theme/hc_colors.dart';
import '../theme/hc_motion.dart';
import '../theme/hc_typography.dart';
import '../utils/password_strength.dart';
import '../utils/validators.dart';

/// Four-segment strength bar + checklist of the actual password rules.
/// Strength is shown with text as well as colour (accessible).
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});
  final String password;

  @override
  Widget build(BuildContext context) {
    final s = PasswordStrength.evaluate(password);
    final color = switch (s) {
      PasswordStrength.empty => HcColors.plumRaised,
      PasswordStrength.weak => HcColors.error,
      PasswordStrength.fair => HcColors.warning,
      PasswordStrength.good => HcColors.gold,
      PasswordStrength.strong => HcColors.success,
    };
    final d = HcMotion.of(context, HcMotion.medium);

    final rules = <(String, bool)>[
      (
        '${Validators.passwordMin}+ characters',
        password.length >= Validators.passwordMin,
      ),
      ('A letter', RegExp(r'[A-Za-z]').hasMatch(password)),
      ('A number', RegExp(r'\d').hasMatch(password)),
    ];

    return Semantics(
      container: true,
      label:
          s == PasswordStrength.empty ? null : 'Password strength: ${s.label}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 1; i <= 4; i++) ...[
                Expanded(
                  child: AnimatedContainer(
                    duration: d,
                    curve: HcMotion.enter,
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= s.level ? color : HcColors.plumRaised,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (i < 4) const SizedBox(width: 6),
              ],
              const SizedBox(width: 12),
              AnimatedSwitcher(
                duration: d,
                child: Text(
                  s.label,
                  key: ValueKey(s),
                  style: HcText.caption.copyWith(
                    color:
                        color == HcColors.plumRaised
                            ? HcColors.sandMuted
                            : color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              for (final (label, ok) in rules)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: d,
                      child: Icon(
                        ok
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked,
                        key: ValueKey(ok),
                        size: 15,
                        color: ok ? HcColors.success : HcColors.sandMuted,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: HcText.caption.copyWith(
                        color: ok ? HcColors.sand : HcColors.sandMuted,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
