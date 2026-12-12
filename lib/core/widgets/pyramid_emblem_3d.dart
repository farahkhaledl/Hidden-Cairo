import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/hc_colors.dart';
import '../theme/hc_motion.dart';

/// Hidden Cairo emblem rendered as actual 3D geometry: a stepped pyramid with
/// a gilded capstone and an orbit ring.
///
/// This is real 3D, not a shadow trick: the mesh is defined in model space,
/// rotated with yaw/pitch matrices, perspective-projected, back-face culled,
/// depth-sorted (painter's algorithm) and Lambert-shaded against a fixed
/// light every frame. It costs a handful of polygons, so it runs on low-end
/// devices without a 3D engine or asset download.
///
/// Motion budget: one short intro turn, then it rests. The user can drag to
/// spin it (with inertial fling). Under reduced motion it renders at its
/// resting angle with no intro; dragging still works because it is
/// user-initiated.
class PyramidEmblem3D extends StatefulWidget {
  const PyramidEmblem3D({super.key, this.size = 120, this.interactive = true});

  final double size;
  final bool interactive;

  @override
  State<PyramidEmblem3D> createState() => _PyramidEmblem3DState();
}

class _PyramidEmblem3DState extends State<PyramidEmblem3D>
    with SingleTickerProviderStateMixin {
  static const double _restYaw = 0.62;
  // The controller value *is* the yaw angle (radians).
  late final AnimationController _c = AnimationController.unbounded(
    vsync: this,
    value: _restYaw,
  );
  bool _introDone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_introDone) return;
    _introDone = true;
    if (HcMotion.reduced(context)) return;
    _c.value = _restYaw - 1.9;
    _c.animateTo(
      _restYaw,
      duration: const Duration(milliseconds: 1600),
      curve: Curves.easeOutCubic,
    );
  }

  void _onDragUpdate(DragUpdateDetails d) {
    _c.stop();
    _c.value += d.delta.dx / widget.size * 2.4;
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dx / widget.size * 2.4;
    if (v.abs() < .05 || HcMotion.reduced(context)) return;
    _c.animateWith(FrictionSimulation(0.12, _c.value, v));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final painter = AnimatedBuilder(
      animation: _c,
      builder:
          (context, _) => CustomPaint(
            size: Size.square(widget.size),
            painter: _PyramidPainter(yaw: _c.value),
          ),
    );
    return Semantics(
      image: true,
      label: 'Hidden Cairo emblem: a golden pyramid',
      child: RepaintBoundary(
        child:
            widget.interactive
                ? GestureDetector(
                  onHorizontalDragUpdate: _onDragUpdate,
                  onHorizontalDragEnd: _onDragEnd,
                  child: painter,
                )
                : painter,
      ),
    );
  }
}

class _V {
  const _V(this.x, this.y, this.z);
  final double x, y, z;
  _V operator -(_V o) => _V(x - o.x, y - o.y, z - o.z);
  _V operator +(_V o) => _V(x + o.x, y + o.y, z + o.z);
  _V scale(double s) => _V(x * s, y * s, z * s);
  double dot(_V o) => x * o.x + y * o.y + z * o.z;
  _V cross(_V o) => _V(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  _V norm() {
    final l = math.sqrt(dot(this));
    return l == 0 ? this : scale(1 / l);
  }

  static _V lerp(_V a, _V b, double t) => a + (b - a).scale(t);
}

class _Face {
  _Face(this.pts, this.kind, {this.courses = 0});
  final List<_V> pts; // model space, counter-clockwise seen from outside
  final int kind; // 0 stone, 1 capstone, 2 base
  final int courses; // engraved block lines across the face
}

class _PyramidPainter extends CustomPainter {
  _PyramidPainter({required this.yaw});
  final double yaw;

  static const double _pitch = -0.38; // look slightly from above
  static const double _camDist = 4.2;
  static final _V _light = const _V(-0.45, 0.75, 0.6).norm();

  static final List<_Face> _mesh = () {
    const b = -0.62, apexY = 0.95, cut = 0.55;
    const corners = [_V(-1, b, 1), _V(1, b, 1), _V(1, b, -1), _V(-1, b, -1)];
    const apex = _V(0, apexY, 0);
    final t = (cut - b) / (apexY - b);
    final ring = [for (final c in corners) _V.lerp(c, apex, t)];
    final faces = <_Face>[];
    for (var i = 0; i < 4; i++) {
      final j = (i + 1) % 4;
      faces.add(
        _Face([corners[i], corners[j], ring[j], ring[i]], 0, courses: 4),
      );
      faces.add(_Face([ring[i], ring[j], apex], 1));
    }
    faces.add(_Face(corners.reversed.toList(), 2));
    return faces;
  }();

  _V _rot(_V p) {
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final x1 = p.x * cy + p.z * sy;
    final z1 = -p.x * sy + p.z * cy;
    final cp = math.cos(_pitch), sp = math.sin(_pitch);
    final y2 = p.y * cp - z1 * sp;
    final z2 = p.y * sp + z1 * cp;
    return _V(x1, y2, z2);
  }

  Offset _proj(_V p, Size s) {
    final f = s.width * 1.05;
    final k = f / (_camDist - p.z);
    return Offset(s.width / 2 + p.x * k * .5, s.height * .54 - p.y * k * .5);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // soft glow behind the emblem
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      c,
      size.width * .5,
      Paint()
        ..shader = RadialGradient(
          colors: [HcColors.gold.withValues(alpha: .22), Colors.transparent],
        ).createShader(Rect.fromCircle(center: c, radius: size.width * .5)),
    );

    // Orbit ring, split into back/front halves around the mesh.
    final ring = <(_V, Offset)>[];
    for (var i = 0; i <= 72; i++) {
      final a = i / 72 * math.pi * 2;
      final p = _rot(_V(math.cos(a) * 1.55, -0.62, math.sin(a) * 1.55));
      ring.add((p, _proj(p, size)));
    }
    final ringPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * .012
          ..strokeCap = StrokeCap.round;
    void drawRing(bool front) {
      for (var i = 0; i < ring.length - 1; i++) {
        final a = ring[i], b = ring[i + 1];
        final isFront = (a.$1.z + b.$1.z) / 2 > 0;
        if (isFront != front) continue;
        ringPaint.color = HcColors.goldLight.withValues(
          alpha: front ? .75 : .25,
        );
        canvas.drawLine(a.$2, b.$2, ringPaint);
      }
    }

    drawRing(false);

    const cam = _V(0, 0, _camDist);
    final visible =
        <
          ({
            List<Offset> pts,
            double depth,
            double light,
            _Face f,
            List<_V> world,
          })
        >[];
    for (final f in _mesh) {
      final w = f.pts.map(_rot).toList();
      final n = (w[1] - w[0]).cross(w[2] - w[0]).norm();
      final centroid = w.reduce((a, b) => a + b).scale(1 / w.length);
      if (n.dot(cam - centroid) <= 0) continue; // back-face cull
      final lambert = math.max(0.0, n.dot(_light));
      visible.add((
        pts: w.map((p) => _proj(p, size)).toList(),
        depth: centroid.z,
        light: .25 + .75 * lambert,
        f: f,
        world: w,
      ));
    }
    visible.sort((a, b) => a.depth.compareTo(b.depth)); // far → near

    final edge =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * .008
          ..strokeJoin = StrokeJoin.round
          ..color = HcColors.goldLight.withValues(alpha: .55);

    for (final v in visible) {
      final path = Path()..addPolygon(v.pts, true);
      final Color fill = switch (v.f.kind) {
        1 => Color.lerp(HcColors.bronze, const Color(0xFFFFE7B8), v.light)!,
        2 => Color.lerp(HcColors.night, HcColors.bronzeDeep, v.light * .6)!,
        _ => Color.lerp(const Color(0xFF3A2433), HcColors.gold, v.light)!,
      };
      canvas.drawPath(path, Paint()..color = fill);

      if (v.f.courses > 0) {
        final course =
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = size.width * .004
              ..color = HcColors.night.withValues(alpha: .35);
        final w = v.world;
        for (var k = 1; k <= v.f.courses; k++) {
          final t = k / (v.f.courses + 1);
          final l = _proj(_V.lerp(w[0], w[3], t), size);
          final r = _proj(_V.lerp(w[1], w[2], t), size);
          canvas.drawLine(l, r, course);
        }
      }
      canvas.drawPath(path, edge);
    }

    drawRing(true);
  }

  @override
  bool shouldRepaint(_PyramidPainter old) => old.yaw != yaw;
}
