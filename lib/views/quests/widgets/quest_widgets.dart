import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_motion.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/cairo_backdrop.dart';
import '../../../core/widgets/hc_button.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../models/quests/quest.dart';
import 'quest_ambience.dart';

/// Shared page frame for quest screens: night backdrop, transparent app bar,
/// safe area and a readable max width on tablets.
class QuestScaffold extends StatelessWidget {
  const QuestScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.closeIcon = false,
    this.skylineHeight = .22,
    this.bottom,
    this.ambience = 1,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;

  /// Shows an "×" (leave the flow) instead of a back arrow.
  final bool closeIcon;
  final double skylineHeight;

  /// Pinned bottom area (primary actions).
  final Widget? bottom;

  /// Strength of the drifting gold background movement ([QuestAmbience]).
  final double ambience;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading:
            canPop
                ? IconButton(
                  tooltip: closeIcon ? 'Close' : 'Back',
                  icon: Icon(
                    closeIcon
                        ? Icons.close_rounded
                        : Icons.arrow_back_ios_new_rounded,
                    color: HcColors.ivory,
                    size: closeIcon ? 24 : 20,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                )
                : null,
        title: Text(title, overflow: TextOverflow.ellipsis),
        actions: actions,
      ),
      body: Stack(
        children: [
          Positioned.fill(child: CairoBackdrop(skylineHeight: skylineHeight)),
          Positioned.fill(child: QuestAmbience(intensity: ambience)),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  children: [
                    Expanded(child: body),
                    if (bottom != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          HcSpace.lg,
                          HcSpace.sm,
                          HcSpace.lg,
                          HcSpace.md,
                        ),
                        child: bottom,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Safe state for a missing quest id or step (never a crash or blank page).
class QuestMissingView extends StatelessWidget {
  const QuestMissingView({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) => QuestScaffold(
    title: 'Quest',
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(HcSpace.lg),
        child: HcCard(
          translucent: true,
          blur: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.explore_off_rounded,
                size: 40,
                color: HcColors.gold,
              ),
              const SizedBox(height: HcSpace.md),
              Text('Quest not found', style: HcText.headline),
              const SizedBox(height: HcSpace.sm),
              Text(
                message ??
                    'This quest step isn’t available. Go back and pick a '
                        'quest from the list.',
                style: HcText.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: HcSpace.lg),
              HcButton(
                label: 'Back',
                variant: HcButtonVariant.outline,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Small rounded label (status, difficulty, steps...).
class QuestChip extends StatelessWidget {
  const QuestChip({
    super.key,
    required this.label,
    this.icon,
    this.color = HcColors.sand,
    this.filled = false,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color:
          filled
              ? color.withValues(alpha: 0.18)
              : HcColors.plumRaised.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(HcRadii.button),
      border: Border.all(color: color.withValues(alpha: 0.45)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
        ],
        Text(
          label,
          style: HcText.caption.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

/// Status chip with an icon, so status never relies on colour alone.
class QuestStatusChip extends StatelessWidget {
  const QuestStatusChip({super.key, required this.status});
  final QuestStatus status;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (status) {
      QuestStatus.locked => (Icons.lock_rounded, HcColors.sandMuted),
      QuestStatus.available => (Icons.explore_rounded, HcColors.goldLight),
      QuestStatus.inProgress => (Icons.hourglass_top_rounded, HcColors.warning),
      QuestStatus.completed => (Icons.check_circle_rounded, HcColors.success),
    };
    return QuestChip(
      label: status.label,
      icon: icon,
      color: color,
      filled: status != QuestStatus.locked,
    );
  }
}

/// "+200 XP" pill.
class QuestXpPill extends StatelessWidget {
  const QuestXpPill({super.key, required this.xp, this.large = false});
  final int xp;
  final bool large;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: large ? 16 : 10,
      vertical: large ? 8 : 4,
    ),
    decoration: BoxDecoration(
      gradient: HcColors.goldButton,
      borderRadius: BorderRadius.circular(HcRadii.button),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.star_rounded,
          size: large ? 20 : 14,
          color: HcColors.plumDeep,
        ),
        const SizedBox(width: 4),
        Text(
          '+$xp XP',
          style: (large ? HcText.button : HcText.caption).copyWith(
            color: HcColors.plumDeep,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

/// Landmark image with a fallback and a bottom fade.
class QuestImage extends StatelessWidget {
  const QuestImage({
    super.key,
    required this.quest,
    this.aspectRatio = 16 / 10,
  });
  final Quest quest;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final image = quest.location?.image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(HcRadii.card),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              Image.asset(
                image,
                fit: BoxFit.cover,
                // Source art is 200x200: decode at native size and upscale
                // with high-quality filtering instead of a forced resize.
                filterQuality: FilterQuality.high,
                errorBuilder: (_, __, ___) => const _ImageFallback(),
              )
            else
              const _ImageFallback(),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xAA16101A)],
                    stops: [0.5, 1.0],
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(HcRadii.card),
                border: Border.all(color: HcColors.goldHairline),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [HcColors.plumRaised, HcColors.night],
      ),
    ),
    child: Center(
      child: Icon(Icons.mosque_rounded, size: 44, color: HcColors.gold),
    ),
  );
}

/// "Step 2 of 3" with diamond markers, echoing the reference's ornaments.
class QuestStepIndicator extends StatelessWidget {
  const QuestStepIndicator({
    super.key,
    required this.current,
    required this.total,
    this.doneCount,
  });

  /// 1-based step being played.
  final int current;
  final int total;

  /// Steps already finished (defaults to `current - 1`).
  final int? doneCount;

  @override
  Widget build(BuildContext context) {
    final done = doneCount ?? current - 1;
    return Semantics(
      label: 'Step $current of $total',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < total; i++) ...[
                if (i > 0)
                  Container(
                    width: 22,
                    height: 1,
                    color: i <= done ? HcColors.gold : HcColors.goldHairline,
                  ),
                Transform.rotate(
                  angle: math.pi / 4,
                  child: AnimatedContainer(
                    duration: HcMotion.of(context, HcMotion.medium),
                    width: i + 1 == current ? 12 : 9,
                    height: i + 1 == current ? 12 : 9,
                    decoration: BoxDecoration(
                      color:
                          i < done
                              ? HcColors.gold
                              : i + 1 == current
                              ? HcColors.goldLight.withValues(alpha: 0.25)
                              : Colors.transparent,
                      border: Border.all(
                        color:
                            i < done || i + 1 == current
                                ? HcColors.goldLight
                                : HcColors.goldBorder,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text('$current / $total', style: HcText.caption),
        ],
      ),
    );
  }
}

/// Visual state of a quiz answer card.
enum AnswerCardState { idle, selected, correct, incorrect, disabled }

/// Tappable answer option (InkWell ripple) for quiz questions.
class AnswerOptionCard extends StatelessWidget {
  const AnswerOptionCard({
    super.key,
    required this.label,
    required this.letter,
    required this.state,
    this.onTap,
  });

  final String label;
  final String letter;
  final AnswerCardState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (border, fill, icon) = switch (state) {
      AnswerCardState.idle => (HcColors.goldHairline, HcColors.plum, null),
      AnswerCardState.selected => (
        HcColors.goldLight,
        HcColors.gold.withValues(alpha: 0.16),
        null,
      ),
      AnswerCardState.correct => (
        HcColors.success,
        HcColors.success.withValues(alpha: 0.14),
        Icons.check_circle_rounded,
      ),
      AnswerCardState.incorrect => (
        HcColors.error,
        HcColors.error.withValues(alpha: 0.12),
        Icons.cancel_rounded,
      ),
      AnswerCardState.disabled => (
        HcColors.goldHairline.withValues(alpha: 0.5),
        HcColors.plum.withValues(alpha: 0.6),
        null,
      ),
    };
    final glow = state == AnswerCardState.selected;
    return Semantics(
      button: onTap != null,
      selected: state == AnswerCardState.selected,
      label:
          '$letter. $label'
          '${state == AnswerCardState.correct ? ', correct' : ''}'
          '${state == AnswerCardState.incorrect ? ', incorrect' : ''}',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: HcMotion.of(context, HcMotion.fast),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(HcRadii.button),
          border: Border.all(color: border, width: glow ? 1.6 : 1),
          boxShadow:
              glow
                  ? [
                    BoxShadow(
                      color: HcColors.gold.withValues(alpha: 0.28),
                      blurRadius: 16,
                    ),
                  ]
                  : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(HcRadii.button),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HcSpace.md,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        letter,
                        style: HcText.label.copyWith(
                          color: HcColors.goldLight,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: HcSpace.md),
                    Expanded(
                      child: Text(
                        label,
                        style: HcText.bodyStrong.copyWith(
                          color:
                              state == AnswerCardState.disabled
                                  ? HcColors.sandMuted
                                  : HcColors.ivory,
                        ),
                      ),
                    ),
                    if (icon != null) ...[
                      const SizedBox(width: HcSpace.sm),
                      Icon(icon, color: border, size: 22),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ornamental pointed-arch frame (mashrabiya-style) around clue and quiz
/// content, drawn once with a cheap CustomPainter.
class QuestArchFrame extends StatelessWidget {
  const QuestArchFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ArchPainter(),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        HcSpace.lg,
        HcSpace.xxl + HcSpace.md,
        HcSpace.lg,
        HcSpace.lg,
      ),
      child: child,
    ),
  );
}

class _ArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    const archTop = 6.0;
    final shoulder = math.min(70.0, h * 0.18);
    Path arch(double inset) =>
        Path()
          ..moveTo(inset, h - inset)
          ..lineTo(inset, shoulder + inset)
          ..quadraticBezierTo(inset, archTop + inset, w / 2, archTop + inset)
          ..quadraticBezierTo(
            w - inset,
            archTop + inset,
            w - inset,
            shoulder + inset,
          )
          ..lineTo(w - inset, h - inset)
          ..close();

    canvas.drawPath(
      arch(0),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF02A1E2E), Color(0xF21F1622)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      arch(0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = HcColors.goldBorder,
    );
    canvas.drawPath(
      arch(6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = HcColors.goldHairline,
    );
    // Small finial diamond at the arch's peak.
    canvas.save();
    canvas.translate(w / 2, archTop);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(
      const Rect.fromLTWH(-4, -4, 8, 8),
      Paint()..color = HcColors.gold,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Circular glowing emblem for success / failure moments.
class QuestEmblem extends StatefulWidget {
  const QuestEmblem({
    super.key,
    required this.icon,
    this.color = HcColors.gold,
  });
  final IconData icon;
  final Color color;

  @override
  State<QuestEmblem> createState() => _QuestEmblemState();
}

class _QuestEmblemState extends State<QuestEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: HcMotion.slow,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (HcMotion.reduced(context)) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: CurvedAnimation(parent: _c, curve: Curves.easeOutBack),
    child: Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [widget.color.withValues(alpha: 0.35), HcColors.plum],
        ),
        border: Border.all(color: widget.color, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: widget.color.withValues(alpha: 0.35),
            blurRadius: 36,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(widget.icon, size: 54, color: widget.color),
    ),
  );
}

/// Icon for a challenge type.
IconData questChallengeIcon(QuestChallengeType type) => switch (type) {
  QuestChallengeType.quiz => Icons.help_outline_rounded,
  QuestChallengeType.photo => Icons.photo_camera_outlined,
  QuestChallengeType.spotDetail => Icons.center_focus_strong_outlined,
  QuestChallengeType.matchPairs => Icons.link_rounded,
  QuestChallengeType.findClue => Icons.image_search_rounded,
  QuestChallengeType.order => Icons.format_list_numbered_rounded,
  QuestChallengeType.mapHunt => Icons.explore_outlined,
};

/// Celebration headline for a finished step of [type].
String questSuccessTitle(QuestChallengeType type) => switch (type) {
  QuestChallengeType.quiz => 'Correct!',
  QuestChallengeType.photo => 'Photo Submitted',
  QuestChallengeType.spotDetail => 'Detail Spotted!',
  QuestChallengeType.matchPairs => 'All Matched!',
  QuestChallengeType.findClue => 'Clue Found!',
  QuestChallengeType.order => 'Perfect Order!',
  QuestChallengeType.mapHunt => 'Found It!',
};

/// Gold chip naming a mechanic ("Spot the Detail"), with its icon.
class QuestMechanicChip extends StatelessWidget {
  const QuestMechanicChip({super.key, required this.type});
  final QuestChallengeType type;

  @override
  Widget build(BuildContext context) => QuestChip(
    label: type.label,
    icon: questChallengeIcon(type),
    color: HcColors.goldLight,
    filled: true,
  );
}

/// "Discovery unlocked" card: one short verified fact revealed after a step.
class QuestDiscoveryCard extends StatelessWidget {
  const QuestDiscoveryCard({
    super.key,
    required this.fact,
    this.title,
    this.highlight = false,
  });

  final String fact;
  final String? title;

  /// Adds the restrained gold glow used for fresh rewards.
  final bool highlight;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(HcRadii.card),
      boxShadow:
          highlight
              ? [
                BoxShadow(
                  color: HcColors.gold.withValues(alpha: 0.22),
                  blurRadius: 24,
                ),
              ]
              : null,
    ),
    child: HcCard(
      padding: const EdgeInsets.all(HcSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            color: HcColors.goldLight,
            size: 22,
          ),
          const SizedBox(width: HcSpace.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (title ?? 'Discovery unlocked').toUpperCase(),
                  style: HcText.eyebrow,
                ),
                const SizedBox(height: 4),
                Text(fact, style: HcText.body),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Shows the [area] (0..1 rectangle) of a square [image], zoomed to fill:
/// the close-up reference card for Spot the Detail.
class QuestCloseUp extends StatelessWidget {
  const QuestCloseUp({
    super.key,
    required this.image,
    required this.area,
    this.size = 120,
  });

  final String image;
  final Rect area;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Scale so the area's longer side fills the box, centred on the area.
    // Zoom is capped (side >= 0.42, about 2.4x) because the source art is
    // only 200x200; deeper zoom turns the close-up into a blur.
    final side = math.max(area.width, area.height).clamp(0.42, 1.0);
    final scale = 1 / side;
    final c = area.center;
    return ClipRRect(
      borderRadius: BorderRadius.circular(HcRadii.field),
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: HcColors.goldBorder),
            borderRadius: BorderRadius.circular(HcRadii.field),
          ),
          child: ClipRect(
            child: OverflowBox(
              maxWidth: size * scale,
              maxHeight: size * scale,
              alignment: Alignment(
                // Map the area's centre to the box centre.
                ((c.dx - 0.5) / (0.5 - side / 2).clamp(0.0001, 1)).clamp(-1, 1),
                ((c.dy - 0.5) / (0.5 - side / 2).clamp(0.0001, 1)).clamp(-1, 1),
              ),
              child: Image.asset(
                image,
                width: size * scale,
                height: size * scale,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, __, ___) => const _ImageFallback(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tap-to-reveal hint, shared by the clue and challenge screens.
class QuestHint extends StatefulWidget {
  const QuestHint({
    super.key,
    required this.hint,
    this.revealed = false,
    this.onReveal,
  });

  final String hint;

  /// Already revealed earlier (saved in progress).
  final bool revealed;
  final VoidCallback? onReveal;

  @override
  State<QuestHint> createState() => _QuestHintState();
}

class _QuestHintState extends State<QuestHint> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final visible = _open || widget.revealed;
    return AnimatedSwitcher(
      duration: HcMotion.of(context, HcMotion.medium),
      child:
          visible
              ? HcInlineMessage(
                key: const ValueKey('hint'),
                kind: HcFeedbackKind.info,
                message: 'Hint: ${widget.hint}',
              )
              : Align(
                key: const ValueKey('hint-button'),
                child: TextButton.icon(
                  onPressed: () {
                    setState(() => _open = true);
                    widget.onReveal?.call();
                  },
                  icon: const Icon(
                    Icons.lightbulb_outline_rounded,
                    color: HcColors.goldLight,
                  ),
                  label: Text(
                    'Reveal a hint',
                    style: HcText.label.copyWith(color: HcColors.goldLight),
                  ),
                ),
              ),
    );
  }
}
