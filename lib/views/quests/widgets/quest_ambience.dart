import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_motion.dart';

/// Slow, atmospheric background movement for Member 3's quest screens:
/// gold dust drifting upward and two lantern glows that gently "breathe".
///
/// * One [AnimationController] repaints a single [CustomPainter] (no widget
///   rebuilds), isolated by a [RepaintBoundary] so content never repaints.
/// * Respects reduce-motion (OS setting or the app's profile toggle via
///   [HcMotion.reduced]): a still frame is drawn instead.
/// * The ticker comes from [SingleTickerProviderStateMixin], so it pauses
///   automatically inside a disabled [TickerMode] (hidden Explore tabs) and
///   when the route is covered.
class QuestAmbience extends StatefulWidget {
  const QuestAmbience({super.key, this.intensity = 1});

  /// 1 = everyday screens; higher (e.g. 1.6) for celebration screens.
  final double intensity;

  /// One full drift cycle. Long on purpose: movement should be felt, not
  /// watched.
  static const Duration cycle = Duration(seconds: 26);

  @override
  State<QuestAmbience> createState() => QuestAmbienceState();
}

/// Public only so tests can read the drift progress.
class QuestAmbienceState extends State<QuestAmbience>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: QuestAmbience.cycle,
  );

  /// Current position in the drift cycle (0..1).
  @visibleForTesting
  double get progress => _t.value;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (HcMotion.reduced(context)) {
      _t
        ..stop()
        ..value = .35;
    } else if (!_t.isAnimating) {
      _t.repeat();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        key: const ValueKey('quest-ambience'),
        painter: _AmbiencePainter(_t, widget.intensity),
        size: Size.infinite,
      ),
    ),
  );
}

/// A mote's fixed traits; positions are derived from time.
class _Mote {
  const _Mote(this.x, this.phase, this.speed, this.size, this.sway);
  final double x, phase, speed, size, sway;
}

class _AmbiencePainter extends CustomPainter {
  _AmbiencePainter(this.t, this.intensity) : super(repaint: t);

  final Animation<double> t;
  final double intensity;

  // Deterministic field so every screen shares the same calm pattern.
  static final List<_Mote> _motes = () {
    final r = math.Random(1356);
    return List.generate(
      34,
      (_) => _Mote(
        r.nextDouble(),
        r.nextDouble(),
        .6 + r.nextDouble() * .8,
        .8 + r.nextDouble() * 1.8,
        .01 + r.nextDouble() * .025,
      ),
    );
  }();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final v = t.value;
    final w = size.width, h = size.height;
    final k = intensity.clamp(.5, 2.0);

    // Two lantern glows, breathing out of phase.
    for (final (cx, cy, phase) in const [(.12, .16, 0.0), (.9, .3, .5)]) {
      final breath = .5 + .5 * math.sin((v + phase) * math.pi * 4);
      final c = Offset(w * cx, h * cy);
      final radius = w * (.42 + .06 * breath);
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              HcColors.gold.withValues(alpha: (.06 + .05 * breath) * k),
              HcColors.gold.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: radius)),
      );
    }

    // Gold dust rising, swaying, fading in and out over its life.
    final halo = Paint();
    final core = Paint();
    for (final m in _motes) {
      final life = (v * m.speed + m.phase) % 1.0;
      final y = h * (1.05 - life * 1.1);
      final x =
          w * (m.x + m.sway * math.sin((life + m.phase) * math.pi * 2 * 1.5));
      final fade = math.sin(life * math.pi); // 0 → 1 → 0
      final a = (fade * .55 * k).clamp(0.0, 1.0);
      halo.color = HcColors.goldLight.withValues(alpha: a * .22);
      core.color = HcColors.goldLight.withValues(alpha: a);
      final p = Offset(x, y);
      canvas.drawCircle(p, m.size * 3.2, halo);
      canvas.drawCircle(p, m.size * .7, core);
    }
  }

  @override
  bool shouldRepaint(_AmbiencePainter old) =>
      old.t != t || old.intensity != intensity;
}
