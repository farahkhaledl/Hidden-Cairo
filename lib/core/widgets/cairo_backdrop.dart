import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/hc_colors.dart';

/// Layered, vector-drawn Cairo night skyline: sky glow, stars, crescent,
/// distant pyramids, a mid layer of Mamluk domes and minarets, and a dark
/// foreground with warm lit windows and palms.
///
/// Drawn with CustomPainter (no bitmap assets → crisp at any density, ~0 KB).
/// [depthShift] (0..1) moves each layer by a different amount, giving real
/// parallax depth; the auth screens drive it from keyboard visibility so the
/// city "sinks" as the form rises. It is not a continuous animation.
class CairoBackdrop extends StatelessWidget {
  const CairoBackdrop({
    super.key,
    this.depthShift = 0,
    this.skylineHeight = .42,
  });

  final double depthShift;

  /// Fraction of the height covered by the skyline layers.
  final double skylineHeight;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: depthShift),
          duration:
              MediaQuery.maybeDisableAnimationsOf(context) ?? false
                  ? Duration.zero
                  : const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          builder:
              (context, shift, _) => CustomPaint(
                painter: _SkylinePainter(shift: shift, skyline: skylineHeight),
                size: Size.infinite,
              ),
        ),
      ),
    );
  }
}

class _SkylinePainter extends CustomPainter {
  _SkylinePainter({required this.shift, required this.skyline});

  final double shift;
  final double skyline;

  static final List<Offset> _stars = () {
    final r = math.Random(7);
    return List.generate(46, (_) => Offset(r.nextDouble(), r.nextDouble()));
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;

    // Sky
    canvas.drawRect(
      rect,
      Paint()..shader = HcColors.skyGradient.createShader(rect),
    );

    // Horizon glow
    final glowCenter = Offset(w * .5, h * (1 - skyline * .55));
    canvas.drawCircle(
      glowCenter,
      w * .9,
      Paint()
        ..shader = RadialGradient(
          colors: [HcColors.bronze.withValues(alpha: .28), Colors.transparent],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: w * .9)),
    );

    // Stars (upper half only, faint)
    final starPaint = Paint()..color = HcColors.ivory.withValues(alpha: .55);
    for (var i = 0; i < _stars.length; i++) {
      final s = _stars[i];
      final p = Offset(s.dx * w, s.dy * h * .5);
      canvas.drawCircle(p, i % 5 == 0 ? 1.1 : .6, starPaint);
    }

    // Crescent moon
    final moonC = Offset(w * .84, h * .09);
    final moonR = w * .045;
    canvas.saveLayer(
      Rect.fromCircle(center: moonC, radius: moonR * 2),
      Paint(),
    );
    canvas.drawCircle(
      moonC,
      moonR,
      Paint()..color = HcColors.goldLight.withValues(alpha: .9),
    );
    canvas.drawCircle(
      moonC + Offset(moonR * .45, -moonR * .2),
      moonR * .9,
      Paint()..blendMode = BlendMode.dstOut,
    );
    canvas.restore();

    final base = h; // ground line
    final top = h * (1 - skyline);

    // Layer 1: distant pyramids (moves least)
    canvas.save();
    canvas.translate(0, shift * h * .04);
    final pyr = Paint()..color = const Color(0xFF4A3036).withValues(alpha: .85);
    void pyramid(double cx, double width, double height) {
      final y = top + (base - top) * .38;
      canvas.drawPath(
        Path()
          ..moveTo(cx - width / 2, y + height * .02 + (base - top) * .25)
          ..lineTo(cx, y - height)
          ..lineTo(cx + width / 2, y + (base - top) * .25)
          ..close(),
        pyr,
      );
      // lit face
      canvas.drawPath(
        Path()
          ..moveTo(cx, y - height)
          ..lineTo(cx + width / 2, y + (base - top) * .25)
          ..lineTo(cx + width * .08, y + (base - top) * .25)
          ..close(),
        Paint()..color = HcColors.bronze.withValues(alpha: .18),
      );
    }

    pyramid(w * .30, w * .42, h * .13);
    pyramid(w * .58, w * .30, h * .09);
    pyramid(w * .14, w * .18, h * .05);
    canvas.restore();

    // Layer 2: mosque skyline
    canvas.save();
    canvas.translate(0, shift * h * .09);
    final mid = Paint()..color = const Color(0xFF2E1E28);
    final midY = top + (base - top) * .55;
    final midPath = Path()..addRect(Rect.fromLTRB(0, midY, w, base));
    _mosque(midPath, cx: w * .50, groundY: midY, scale: w * .0024);
    _minaret(
      midPath,
      x: w * .30,
      groundY: midY,
      height: h * .25,
      width: w * .022,
    );
    _minaret(
      midPath,
      x: w * .70,
      groundY: midY,
      height: h * .22,
      width: w * .02,
    );
    _dome(midPath, cx: w * .12, groundY: midY, r: w * .06);
    _minaret(
      midPath,
      x: w * .90,
      groundY: midY,
      height: h * .16,
      width: w * .016,
    );
    _dome(midPath, cx: w * .82, groundY: midY, r: w * .045);
    canvas.drawPath(midPath, mid);
    canvas.restore();

    // Layer 3: foreground buildings + palms (moves most)
    canvas.save();
    canvas.translate(0, shift * h * .16);
    final nearY = top + (base - top) * .78;
    final near = Paint()..color = const Color(0xFF150E15);
    final nearPath =
        Path()..addRect(Rect.fromLTRB(-10, nearY, w + 10, base + h));
    final r = math.Random(3);
    var x = -w * .02;
    final windows = <Rect>[];
    while (x < w) {
      final bw = w * (.07 + r.nextDouble() * .09);
      final bh = (base - top) * (.08 + r.nextDouble() * .16);
      nearPath.addRect(Rect.fromLTWH(x, nearY - bh, bw, bh + 2));
      if (r.nextDouble() > .35) {
        windows.add(
          Rect.fromLTWH(x + bw * .3, nearY - bh * .65, w * .012, w * .016),
        );
      }
      x += bw;
    }
    canvas.drawPath(nearPath, near);
    final glow = Paint()..color = HcColors.gold.withValues(alpha: .55);
    for (final wr in windows) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(wr, const Radius.circular(1)),
        glow,
      );
    }
    _palm(canvas, Offset(w * .04, nearY + 4), h * .20, near.color);
    _palm(canvas, Offset(w * .95, nearY + 6), h * .17, near.color);
    canvas.restore();

    // Bottom vignette so content stays legible
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            HcColors.plumDeep.withValues(alpha: .65),
          ],
          stops: const [.55, 1],
        ).createShader(rect),
    );
  }

  void _dome(
    Path p, {
    required double cx,
    required double groundY,
    required double r,
  }) {
    final drumH = r * .5;
    p.addRect(Rect.fromLTRB(cx - r, groundY - drumH, cx + r, groundY + 1));
    p.addArc(
      Rect.fromCircle(center: Offset(cx, groundY - drumH), radius: r),
      math.pi,
      math.pi,
    );
    // finial
    p.addRect(
      Rect.fromLTWH(cx - .8, groundY - drumH - r - r * .35, 1.6, r * .35),
    );
  }

  void _minaret(
    Path p, {
    required double x,
    required double groundY,
    required double height,
    required double width,
  }) {
    final t = groundY - height;
    p.addRect(
      Rect.fromLTRB(x - width / 2, t + width * 2, x + width / 2, groundY + 1),
    );
    // balconies
    for (final f in [.35, .62]) {
      final y = groundY - height * f;
      p.addRect(
        Rect.fromLTRB(x - width * .9, y, x + width * .9, y + width * .35),
      );
    }
    // pointed cap
    p.moveTo(x - width / 2, t + width * 2);
    p.lineTo(x, t);
    p.lineTo(x + width / 2, t + width * 2);
    p.close();
  }

  void _mosque(
    Path p, {
    required double cx,
    required double groundY,
    required double scale,
  }) {
    final s = scale;
    p.addRect(
      Rect.fromLTRB(cx - 70 * s, groundY - 34 * s, cx + 70 * s, groundY + 1),
    );
    _dome(p, cx: cx, groundY: groundY - 34 * s, r: 34 * s);
    _dome(p, cx: cx - 48 * s, groundY: groundY - 30 * s, r: 16 * s);
    _dome(p, cx: cx + 48 * s, groundY: groundY - 30 * s, r: 16 * s);
    _minaret(
      p,
      x: cx - 80 * s,
      groundY: groundY,
      height: 150 * s,
      width: 9 * s,
    );
    _minaret(
      p,
      x: cx + 80 * s,
      groundY: groundY,
      height: 150 * s,
      width: 9 * s,
    );
  }

  void _palm(Canvas c, Offset base, double height, Color color) {
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = height * .035
          ..strokeCap = StrokeCap.round;
    final top = base + Offset(height * .08, -height);
    c.drawPath(
      Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(
          base.dx + height * .12,
          base.dy - height * .5,
          top.dx,
          top.dy,
        ),
      paint,
    );
    final frond = Paint()..color = color;
    for (var i = 0; i < 7; i++) {
      final a = -math.pi / 2 + (i - 3) * .48;
      final len = height * (.34 + (i.isEven ? .04 : 0));
      final end =
          top + Offset(math.cos(a) * len, math.sin(a) * len * .55 + len * .25);
      final ctrl =
          top +
          Offset(math.cos(a) * len * .5, math.sin(a) * len * .5 - len * .08);
      c.drawPath(
        Path()
          ..moveTo(top.dx, top.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy - len * .06, end.dx, end.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy + len * .06, top.dx, top.dy),
        frond,
      );
    }
  }

  @override
  bool shouldRepaint(_SkylinePainter old) =>
      old.shift != shift || old.skyline != skyline;
}
