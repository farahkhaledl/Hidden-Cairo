import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/hc_colors.dart';
import '../theme/hc_motion.dart';
import '../theme/hc_typography.dart';

/// Circular profile photo in a gold frame with outstretched wings, as in the
/// reference profile screen.
///
/// Image priority: [previewBytes] (local, before upload) → [imageUrl]
/// (signed URL) → default avatar (initials or a pharaonic glyph).
/// Changing the image cross-fades with a small scale settle.
class WingedAvatar extends StatelessWidget {
  const WingedAvatar({
    super.key,
    this.imageUrl,
    this.previewBytes,
    this.initials,
    this.size = 112,
    this.showWings = true,
    this.heroTag,
    this.semanticLabel = 'Profile photo',
  });

  final String? imageUrl;
  final Uint8List? previewBytes;
  final String? initials;
  final double size;
  final bool showWings;
  final Object? heroTag;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final duration = HcMotion.of(context, HcMotion.medium);
    final ImageProvider? provider =
        previewBytes != null
            ? MemoryImage(previewBytes!)
            : (imageUrl != null && imageUrl!.isNotEmpty)
            ? NetworkImage(imageUrl!)
            : null;

    final keyValue =
        previewBytes != null
            ? 'mem${previewBytes!.length}${previewBytes!.hashCode}'
            : imageUrl ?? 'default-$initials';

    Widget photo = AnimatedSwitcher(
      duration: duration,
      switchInCurve: HcMotion.enter,
      transitionBuilder:
          (child, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(
              scale: Tween(begin: .92, end: 1.0).animate(a),
              child: child,
            ),
          ),
      child: ClipOval(
        key: ValueKey(keyValue),
        child: SizedBox.square(
          dimension: size,
          child:
              provider == null
                  ? _DefaultAvatar(initials: initials, size: size)
                  : Image(
                    image: provider,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    // Initials until the first frame decodes (no spinner: avoids
                    // an endless animation while offline).
                    frameBuilder:
                        (context, child, frame, sync) =>
                            frame == null && !sync
                                ? _DefaultAvatar(initials: initials, size: size)
                                : child,
                    errorBuilder:
                        (_, __, ___) =>
                            _DefaultAvatar(initials: initials, size: size),
                  ),
        ),
      ),
    );

    photo = Container(
      padding: EdgeInsets.all(size * .035),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(
          colors: [
            HcColors.goldLight,
            HcColors.bronze,
            HcColors.goldLight,
            HcColors.bronzeDeep,
            HcColors.goldLight,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: HcColors.gold.withValues(alpha: .25),
            blurRadius: size * .2,
          ),
        ],
      ),
      child: Container(
        padding: EdgeInsets.all(size * .02),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: HcColors.plumDeep,
        ),
        child: photo,
      ),
    );

    if (heroTag != null) photo = Hero(tag: heroTag!, child: photo);

    final framed = Semantics(image: true, label: semanticLabel, child: photo);
    if (!showWings) return framed;

    return SizedBox(
      width: size * 2.6,
      height: size * 1.2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: CustomPaint(painter: _WingsPainter()),
            ),
          ),
          framed,
        ],
      ),
    );
  }
}

class _DefaultAvatar extends StatelessWidget {
  const _DefaultAvatar({this.initials, required this.size});
  final String? initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [HcColors.plumAccent, HcColors.plum],
        ),
      ),
      child: Center(
        child:
            (initials != null && initials!.isNotEmpty)
                ? Text(
                  initials!,
                  style: HcText.title.copyWith(
                    fontSize: size * .34,
                    color: HcColors.goldLight,
                  ),
                )
                : Icon(
                  Icons.person_outline_rounded,
                  size: size * .46,
                  color: HcColors.goldLight,
                ),
      ),
    );
  }
}

/// Stylised Isis-style wings: layered feather rows, gold gradient.
class _WingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height * .5;
    final span = size.width * .5;
    for (final side in [-1.0, 1.0]) {
      for (var row = 0; row < 3; row++) {
        final feathers = 7 - row;
        final rowLen = span * (1 - row * .2);
        for (var i = 0; i < feathers; i++) {
          final t = i / (feathers - 1);
          final angle = (-0.55 + t * 0.95) + row * .06; // fan upward
          final len = rowLen * (1 - t * .35);
          final root = Offset(cx + side * size.height * .32, cy + row * 6 - 4);
          final tip =
              root +
              Offset(
                side * math.cos(angle) * len,
                -math.sin(angle) * len * .55,
              );
          final width = size.height * (.07 - row * .012);
          final dir = (tip - root);
          final nrm = Offset(-dir.dy, dir.dx) / dir.distance * width;
          final path =
              Path()
                ..moveTo(root.dx, root.dy)
                ..quadraticBezierTo(
                  (root + tip).dx / 2 + nrm.dx,
                  (root + tip).dy / 2 + nrm.dy,
                  tip.dx,
                  tip.dy,
                )
                ..quadraticBezierTo(
                  (root + tip).dx / 2 - nrm.dx * .3,
                  (root + tip).dy / 2 - nrm.dy * .3,
                  root.dx,
                  root.dy,
                )
                ..close();
          final bounds = Rect.fromPoints(root, tip).inflate(width);
          canvas.drawPath(
            path,
            Paint()
              ..shader = LinearGradient(
                colors: [
                  HcColors.bronze.withValues(alpha: .95 - row * .15),
                  HcColors.goldLight.withValues(alpha: .85 - row * .15),
                ],
              ).createShader(bounds),
          );
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = .8
              ..color = HcColors.night.withValues(alpha: .45),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
