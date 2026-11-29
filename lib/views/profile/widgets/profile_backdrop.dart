import 'package:flutter/material.dart';

import '../../../core/theme/hc_colors.dart';

/// Calm background for profile/settings: dark plum with a warm glow behind
/// the avatar and a faint geometric (pharaonic frieze) border line.
/// Static: no animation cost.
class ProfileBackdrop extends StatelessWidget {
  const ProfileBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.75),
            radius: 1.1,
            colors: [Color(0xFF3B2836), HcColors.plumDeep, HcColors.night],
            stops: [0, .55, 1],
          ),
        ),
        child: CustomPaint(painter: _FriezePainter(), child: child),
      );
}

class _FriezePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = HcColors.gold.withValues(alpha: .07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const inset = 10.0, step = 18.0;
    // stepped "Greek-key / pharaonic" border along the left & right edges
    for (final x in [inset, size.width - inset]) {
      final dir = x == inset ? 1.0 : -1.0;
      final path = Path()..moveTo(x, 0);
      for (double y = 0; y < size.height; y += step) {
        path
          ..lineTo(x, y + step * .5)
          ..lineTo(x + dir * 5, y + step * .5)
          ..lineTo(x + dir * 5, y + step)
          ..lineTo(x, y + step);
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
