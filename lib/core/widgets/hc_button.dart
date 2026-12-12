import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/hc_colors.dart';
import '../theme/hc_motion.dart';
import '../theme/hc_theme.dart';
import '../theme/hc_typography.dart';

enum HcButtonVariant { gold, outline, danger }

/// The warm bronze/gold pill button from the reference ("Get Started →").
///
/// * Disabled when [onPressed] is null or [loading] is true, so a request
///   can't be submitted twice.
/// * Press feedback: a short scale-down + highlight (skipped under reduced
///   motion).
/// * Exposes a proper button semantics node with busy state for screen
///   readers.
class HcButton extends StatefulWidget {
  const HcButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.trailingArrow = false,
    this.variant = HcButtonVariant.gold,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool trailingArrow;
  final HcButtonVariant variant;
  final bool expand;

  @override
  State<HcButton> createState() => _HcButtonState();
}

class _HcButtonState extends State<HcButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _setPressed(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = HcMotion.reduced(context);
    final isGold = widget.variant == HcButtonVariant.gold;
    final isDanger = widget.variant == HcButtonVariant.danger;

    final fg =
        isGold
            ? HcColors.plumDeep
            : isDanger
            ? HcColors.error
            : HcColors.goldLight;

    final decoration = BoxDecoration(
      gradient: isGold && _enabled ? HcColors.goldButton : null,
      color:
          isGold
              ? (_enabled ? null : HcColors.bronzeDeep.withValues(alpha: 0.55))
              : HcColors.plum.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(HcRadii.button),
      border: Border.all(
        color:
            isDanger
                ? HcColors.error.withValues(alpha: 0.6)
                : isGold
                ? HcColors.goldLight.withValues(alpha: 0.7)
                : HcColors.goldBorder,
        width: 1,
      ),
      boxShadow:
          isGold && _enabled
              ? [
                BoxShadow(
                  color: HcColors.gold.withValues(
                    alpha: _pressed ? 0.18 : 0.32,
                  ),
                  blurRadius: _pressed ? 8 : 18,
                  offset: const Offset(0, 6),
                ),
              ]
              : null,
    );

    final content = AnimatedSwitcher(
      duration: HcMotion.of(context, HcMotion.fast),
      child:
          widget.loading
              ? SizedBox(
                key: const ValueKey('loading'),
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: fg,
                  semanticsLabel: 'Loading',
                ),
              )
              : Row(
                key: const ValueKey('label'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, size: 20, color: fg),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      overflow: TextOverflow.ellipsis,
                      style: HcText.button.copyWith(
                        color: _enabled ? fg : fg.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                  if (widget.trailingArrow) ...[
                    const SizedBox(width: 10),
                    Icon(Icons.arrow_forward_rounded, size: 20, color: fg),
                  ],
                ],
              ),
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.loading ? '${widget.label}, in progress' : widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => _setPressed(true) : null,
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap:
            _enabled
                ? () {
                  HapticFeedback.selectionClick();
                  widget.onPressed!();
                }
                : null,
        child: AnimatedScale(
          scale: _pressed && !reduced ? 0.97 : 1,
          duration: HcMotion.fast,
          curve: HcMotion.enter,
          child: AnimatedContainer(
            duration: HcMotion.of(context, HcMotion.fast),
            constraints: const BoxConstraints(minHeight: 54, minWidth: 120),
            width: widget.expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: decoration,
            alignment: Alignment.center,
            child: content,
          ),
        ),
      ),
    );
  }
}
