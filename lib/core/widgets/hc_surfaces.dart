import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/hc_colors.dart';
import '../theme/hc_motion.dart';
import '../theme/hc_theme.dart';
import '../theme/hc_typography.dart';
import 'hc_button.dart';

/// Gold-outlined dark card (reference: quest cards, stat tiles).
///
/// When [translucent] is `true`, renders a rich semi-opaque frosted surface
/// without allocating an expensive GPU [BackdropFilter] pass (safe inside
/// scrollable lists and over animated layers). Set [blur] to `true` ONLY on a
/// single static overlay card where real Gaussian blur is needed.
class HcCard extends StatelessWidget {
  const HcCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(HcSpace.lg),
    this.translucent = false,
    this.blur = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Semi-opaque frosted variant for cards floating over imagery.
  final bool translucent;

  /// Live Gaussian [BackdropFilter] blur for translucent cards (default on,
  /// as originally designed). Pass `false` inside long scrolling lists.
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color:
            translucent
                ? HcColors.plum.withValues(alpha: blur ? 0.72 : 0.88)
                : HcColors.plum,
        borderRadius: BorderRadius.circular(HcRadii.card),
        border: Border.all(color: HcColors.goldHairline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: blur ? 0.35 : 0.30),
            blurRadius: blur ? 24 : 16,
            offset: Offset(0, blur ? 12 : 8),
          ),
        ],
      ),
      child: child,
    );
    if (!translucent || !blur) return box;
    return ClipRRect(
      borderRadius: BorderRadius.circular(HcRadii.card),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: box,
      ),
    );
  }
}

/// Small engraved section header: "ACCOUNT", "SECURITY", ...
class HcSectionLabel extends StatelessWidget {
  const HcSectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, HcSpace.lg, 4, HcSpace.sm),
    child: Semantics(
      header: true,
      child: Text(text.toUpperCase(), style: HcText.eyebrow),
    ),
  );
}

/// Ornamental divider with a small diamond, echoing the reference frames.
class HcOrnamentDivider extends StatelessWidget {
  const HcOrnamentDivider({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    Widget line() =>
        Expanded(child: Container(height: 0.8, color: HcColors.goldHairline));
    return ExcludeSemantics(
      excluding: label == null,
      child: Row(
        children: [
          line(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child:
                label == null
                    ? Transform.rotate(
                      angle: math.pi / 4,
                      child: Container(
                        width: 6,
                        height: 6,
                        color: HcColors.gold,
                      ),
                    )
                    : Text(label!, style: HcText.caption),
          ),
          line(),
        ],
      ),
    );
  }
}

/// Horizontal shake used as validation feedback when a submit fails.
class HcShake extends StatefulWidget {
  const HcShake({super.key, required this.child});
  final Widget child;

  @override
  HcShakeState createState() => HcShakeState();
}

class HcShakeState extends State<HcShake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  void shake() {
    if (HcMotion.reduced(context)) return;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) {
      final t = _c.value;
      final dx = math.sin(t * math.pi * 6) * 8 * (1 - t);
      return Transform.translate(offset: Offset(dx, 0), child: child);
    },
  );
}

enum HcFeedbackKind { success, error, info }

/// Snackbar with icon + text (never colour alone) for success/error states.
abstract final class HcFeedback {
  static void show(
    BuildContext context,
    String message, {
    HcFeedbackKind kind = HcFeedbackKind.info,
  }) {
    final (icon, color) = switch (kind) {
      HcFeedbackKind.success => (Icons.check_circle_rounded, HcColors.success),
      HcFeedbackKind.error => (Icons.error_outline_rounded, HcColors.error),
      HcFeedbackKind.info => (Icons.info_outline_rounded, HcColors.gold),
    };
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  static void success(BuildContext c, String m) =>
      show(c, m, kind: HcFeedbackKind.success);
  static void error(BuildContext c, String m) =>
      show(c, m, kind: HcFeedbackKind.error);
}

/// Inline banner for persistent form-level errors (e.g. "wrong password").
class HcInlineMessage extends StatelessWidget {
  const HcInlineMessage({
    super.key,
    required this.message,
    this.kind = HcFeedbackKind.error,
  });

  final String message;
  final HcFeedbackKind kind;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (kind) {
      HcFeedbackKind.success => (Icons.check_circle_rounded, HcColors.success),
      HcFeedbackKind.error => (Icons.error_outline_rounded, HcColors.error),
      HcFeedbackKind.info => (Icons.info_outline_rounded, HcColors.gold),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(HcRadii.field),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: HcText.body.copyWith(color: HcColors.ivory),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Themed confirmation dialog. Returns true only on explicit confirmation.
Future<bool> showHcConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
  String cancelLabel = 'Cancel',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder:
        (ctx) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          actions: [
            Row(
              children: [
                Expanded(
                  child: HcButton(
                    label: cancelLabel,
                    variant: HcButtonVariant.outline,
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: HcButton(
                    label: confirmLabel,
                    variant:
                        destructive
                            ? HcButtonVariant.danger
                            : HcButtonVariant.gold,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
  );
  return result ?? false;
}
