import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_motion.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../models/location.dart';

/// Interactive antique-gold teardrop map pin matching the landmark pins on
/// `assets/images/hidden_cairo_map.png`.
///
/// Animates with a staggered vertical float, expanding beacon ripple, and
/// soft gold glow (disabled when reduced motion is enabled).
class MapLocationMarker extends StatefulWidget {
  const MapLocationMarker({
    super.key,
    required this.location,
    required this.onTap,
    this.highlighted = false,
    this.staggerIndex = 0,
  });

  final Location location;
  final VoidCallback onTap;
  final bool highlighted;
  final int staggerIndex;

  @override
  State<MapLocationMarker> createState() => _MapLocationMarkerState();
}

class _MapLocationMarkerState extends State<MapLocationMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _pressed = false;
  bool _hovered = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = HcMotion.reduced(context);
    if (reduced) {
      _controller.stop();
      _controller.value = 0.0;
      _started = false;
    } else if (!_started) {
      _started = true;
      _controller.value = (widget.staggerIndex * 0.14) % 1.0;
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = HcMotion.reduced(context);
    final pinScale =
        _pressed
            ? 0.9
            : (_hovered || widget.highlighted)
            ? 1.12
            : 1.0;

    return Semantics(
      button: true,
      label: '${widget.location.name}, ${widget.location.category.label}',
      hint: 'Double tap to view landmark details',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          child: SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedScale(
                  scale: reduced ? 1.0 : pinScale,
                  duration: HcMotion.fast,
                  curve: HcMotion.enter,
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final t = _controller.value;
                      final wave = math.sin(t * math.pi * 2);
                      final floatY = reduced ? 0.0 : wave * 2.5;
                      final rippleProgress = t;
                      final rippleAlpha =
                          reduced ? 0.25 : (1.0 - rippleProgress) * 0.55;
                      final rippleSize =
                          reduced ? 18.0 : 10.0 + rippleProgress * 22.0;
                      final glowAlpha =
                          reduced ? 0.35 : 0.28 + (wave + 1) * 0.14;

                      return Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          // Expanding beacon ripple at the pin tip.
                          Positioned(
                            bottom: 8,
                            child: Container(
                              width: rippleSize,
                              height: rippleSize * 0.45,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: HcColors.goldLight.withValues(
                                    alpha: rippleAlpha,
                                  ),
                                  width: 1.3,
                                ),
                                color: HcColors.gold.withValues(
                                  alpha: rippleAlpha * 0.25,
                                ),
                              ),
                            ),
                          ),
                          // Floating teardrop pin matching the map illustration.
                          Transform.translate(
                            offset: Offset(0, floatY - 2),
                            child: CustomPaint(
                              size: Size(
                                widget.highlighted ? 28 : 24,
                                widget.highlighted ? 36 : 32,
                              ),
                              painter: _MapPinPainter(glowAlpha: glowAlpha),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                // Instant hover label showing the landmark name.
                Positioned(
                  bottom: 58,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _hovered ? 1.0 : 0.0,
                      duration: HcMotion.of(context, HcMotion.fast),
                      child: AnimatedSlide(
                        offset: _hovered ? Offset.zero : const Offset(0, 0.2),
                        duration: HcMotion.of(context, HcMotion.fast),
                        curve: HcMotion.enter,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: HcColors.plum.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: HcColors.goldBorder),
                            boxShadow: [
                              BoxShadow(
                                color: HcColors.night.withValues(alpha: 0.75),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            widget.location.name,
                            maxLines: 1,
                            softWrap: false,
                            style: HcText.caption.copyWith(
                              color: HcColors.ivory,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the glowing antique-gold teardrop map pin with a dark plum inner
/// medallion and geometric gold core, matching the pins on `hidden_cairo_map.png`.
class _MapPinPainter extends CustomPainter {
  const _MapPinPainter({required this.glowAlpha});

  final double glowAlpha;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final headRadius = w * 0.44;
    final headCenter = Offset(w / 2, headRadius + 2);
    final tip = Offset(w / 2, h - 2);

    // Outer ambient glow.
    canvas.drawCircle(
      headCenter,
      headRadius * 1.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            HcColors.goldLight.withValues(alpha: glowAlpha),
            HcColors.gold.withValues(alpha: glowAlpha * 0.35),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: headCenter, radius: headRadius * 1.45),
        ),
    );

    // Teardrop silhouette.
    final pinPath =
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..cubicTo(
            headCenter.dx - headRadius * 0.28,
            h * 0.72,
            headCenter.dx - headRadius,
            headCenter.dy + headRadius * 0.52,
            headCenter.dx - headRadius,
            headCenter.dy,
          )
          ..arcTo(
            Rect.fromCircle(center: headCenter, radius: headRadius),
            math.pi,
            math.pi,
            false,
          )
          ..cubicTo(
            headCenter.dx + headRadius,
            headCenter.dy + headRadius * 0.52,
            headCenter.dx + headRadius * 0.28,
            h * 0.72,
            tip.dx,
            tip.dy,
          )
          ..close();

    // Soft drop shadow.
    canvas.drawShadow(pinPath, HcColors.night, 6, true);

    // Gold gradient fill.
    canvas.drawPath(
      pinPath,
      Paint()
        ..shader = HcColors.goldButton.createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Ivory-gold rim highlight.
    canvas.drawPath(
      pinPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = HcColors.ivory.withValues(alpha: 0.75),
    );

    // Dark plum inner circle.
    final innerR = headRadius * 0.62;
    canvas.drawCircle(headCenter, innerR, Paint()..color = HcColors.plumDeep);

    // Glowing gold octagonal/rounded-square emblem inside the pin head.
    final emblemPath = Path();
    const sides = 8;
    final emblemR = innerR * 0.62;
    for (var i = 0; i < sides; i++) {
      final angle = (i / sides) * math.pi * 2 - math.pi / 8;
      final pt = Offset(
        headCenter.dx + math.cos(angle) * emblemR,
        headCenter.dy + math.sin(angle) * emblemR,
      );
      if (i == 0) {
        emblemPath.moveTo(pt.dx, pt.dy);
      } else {
        emblemPath.lineTo(pt.dx, pt.dy);
      }
    }
    emblemPath.close();

    canvas.drawPath(emblemPath, Paint()..color = HcColors.goldLight);
  }

  @override
  bool shouldRepaint(_MapPinPainter oldDelegate) =>
      oldDelegate.glowAlpha != glowAlpha;
}
