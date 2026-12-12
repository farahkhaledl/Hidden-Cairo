import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/cairo_locations.dart';
import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_motion.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../models/quests/quest.dart';
import '../../explore/widgets/map_location_marker.dart';
import 'quest_widgets.dart';

/// Sends an answer to the controller. Resolves to true (solved), false
/// (wrong, try again) or null (error already shown to the explorer).
typedef ChallengeSubmit = Future<bool?> Function(ChallengeAnswer answer);

/// Builds the reusable renderer for a non-photo, non-quiz challenge.
/// Renderers only collect taps and show feedback; grading happens in the
/// controller through [QuestChallenge.check].
Widget buildChallengeRenderer({
  required QuestChallenge challenge,
  required bool solved,
  required bool enabled,
  required ChallengeSubmit onSubmit,
}) => switch (challenge) {
  SpotDetailChallenge() => SpotDetailRenderer(
    challenge: challenge,
    solved: solved,
    enabled: enabled,
    onSubmit: onSubmit,
  ),
  MatchPairsChallenge() => MatchPairsRenderer(
    challenge: challenge,
    solved: solved,
    enabled: enabled,
    onSubmit: onSubmit,
  ),
  FindClueChallenge() => FindClueRenderer(
    challenge: challenge,
    solved: solved,
    enabled: enabled,
    onSubmit: onSubmit,
  ),
  OrderChallenge() => OrderRenderer(
    challenge: challenge,
    solved: solved,
    enabled: enabled,
    onSubmit: onSubmit,
  ),
  MapHuntChallenge() => MapHuntRenderer(
    challenge: challenge,
    solved: solved,
    enabled: enabled,
    onSubmit: onSubmit,
  ),
  QuizChallenge() || PhotoChallenge() => const SizedBox.shrink(),
};

/// Friendly retry message; [attempt] re-keys it so it re-animates.
class _RetryMessage extends StatelessWidget {
  const _RetryMessage({required this.message, required this.attempt});
  final String message;
  final int attempt;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: HcSpace.md),
    child: AnimatedSwitcher(
      duration: HcMotion.of(context, HcMotion.fast),
      child: HcInlineMessage(key: ValueKey(attempt), message: message),
    ),
  );
}

// ---------------------------------------------------------- Spot the Detail

class SpotDetailRenderer extends StatefulWidget {
  const SpotDetailRenderer({
    super.key,
    required this.challenge,
    required this.solved,
    required this.enabled,
    required this.onSubmit,
  });

  final SpotDetailChallenge challenge;
  final bool solved;
  final bool enabled;
  final ChallengeSubmit onSubmit;

  @override
  State<SpotDetailRenderer> createState() => _SpotDetailRendererState();
}

class _SpotDetailRendererState extends State<SpotDetailRenderer> {
  Offset? _miss;
  int _misses = 0;

  /// After a few misses, a faint frame nudges the explorer toward the area.
  bool get _nudge => _misses >= 3;

  Future<void> _tap(Offset point) async {
    final ok = await widget.onSubmit(SpotAnswer(point));
    if (!mounted || ok != false) return;
    setState(() {
      _miss = point;
      _misses++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ch = widget.challenge;
    final canTap = widget.enabled && !widget.solved;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            QuestCloseUp(image: ch.image, area: ch.reference, size: 96),
            const SizedBox(width: HcSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('FIND THIS', style: HcText.eyebrow),
                  const SizedBox(height: 4),
                  Text(
                    'A close-up from the picture below.',
                    style: HcText.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: HcSpace.md),
        // Capped so the 200x200 source art isn't stretched across a tablet
        // or desktop window.
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Semantics(
              label:
                  'Picture to search. Tap the detail shown in the close-up.'
                  '${widget.solved ? ' Found.' : ''}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(HcRadii.card),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final size = box.biggest;
                      Rect scaled(Rect r) => Rect.fromLTRB(
                        r.left * size.width,
                        r.top * size.height,
                        r.right * size.width,
                        r.bottom * size.height,
                      );
                      return GestureDetector(
                        key: const ValueKey('spot-image'),
                        behavior: HitTestBehavior.opaque,
                        onTapUp:
                            canTap
                                ? (d) => _tap(
                                  Offset(
                                    (d.localPosition.dx / size.width).clamp(
                                      0,
                                      1,
                                    ),
                                    (d.localPosition.dy / size.height).clamp(
                                      0,
                                      1,
                                    ),
                                  ),
                                )
                                : null,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              ch.image,
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.high,
                              errorBuilder:
                                  (_, __, ___) => const ColoredBox(
                                    color: HcColors.plumDeep,
                                  ),
                            ),
                            if (widget.solved || _nudge)
                              for (final t in ch.targets)
                                Positioned.fromRect(
                                  rect: scaled(t),
                                  child: IgnorePointer(
                                    child: _TargetFrame(found: widget.solved),
                                  ),
                                ),
                            if (_miss != null && !widget.solved)
                              Positioned(
                                left: _miss!.dx * size.width - 18,
                                top: _miss!.dy * size.height - 18,
                                child: const IgnorePointer(child: _MissRing()),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_misses > 0 && !widget.solved)
          _RetryMessage(
            attempt: _misses,
            message:
                _nudge
                    ? 'Here’s a nudge: tap inside the glowing frame.'
                    : 'Not there. Compare the close-up and look again.',
          ),
      ],
    );
  }
}

class _TargetFrame extends StatelessWidget {
  const _TargetFrame({required this.found});
  final bool found;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: found ? HcColors.goldLight : HcColors.gold.withValues(alpha: .5),
        width: found ? 2.4 : 1.4,
      ),
      boxShadow: [
        BoxShadow(
          color: HcColors.gold.withValues(alpha: found ? .45 : .2),
          blurRadius: 14,
        ),
      ],
    ),
  );
}

class _MissRing extends StatelessWidget {
  const _MissRing();

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: HcColors.error, width: 2),
      color: HcColors.error.withValues(alpha: .12),
    ),
    child: const Icon(Icons.close_rounded, size: 18, color: HcColors.error),
  );
}

// ---------------------------------------------------------- shared tile

/// Compact tappable card (InkWell) for match / pick interactions.
class _PlayTile extends StatelessWidget {
  const _PlayTile({required this.label, required this.state, this.onTap});

  final String label;
  final AnswerCardState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (border, fill) = switch (state) {
      AnswerCardState.idle => (HcColors.goldHairline, HcColors.plum),
      AnswerCardState.selected => (
        HcColors.goldLight,
        HcColors.gold.withValues(alpha: 0.18),
      ),
      AnswerCardState.correct => (
        HcColors.success,
        HcColors.success.withValues(alpha: 0.14),
      ),
      AnswerCardState.incorrect => (
        HcColors.error,
        HcColors.error.withValues(alpha: 0.14),
      ),
      AnswerCardState.disabled => (
        HcColors.goldHairline.withValues(alpha: .5),
        HcColors.plum.withValues(alpha: .6),
      ),
    };
    final glow = state == AnswerCardState.selected;
    return Semantics(
      button: onTap != null,
      selected: glow,
      label:
          '$label${state == AnswerCardState.correct ? ', matched' : ''}'
          '${state == AnswerCardState.incorrect ? ', not a match' : ''}',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: HcMotion.of(context, HcMotion.fast),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(HcRadii.field),
          border: Border.all(color: border, width: glow ? 1.6 : 1),
          boxShadow:
              glow
                  ? [
                    BoxShadow(
                      color: HcColors.gold.withValues(alpha: .28),
                      blurRadius: 14,
                    ),
                  ]
                  : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(HcRadii.field),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HcSpace.sm + 2,
                  vertical: HcSpace.sm,
                ),
                child: Center(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: HcText.bodyStrong.copyWith(
                      fontSize: 14,
                      height: 1.3,
                      color:
                          state == AnswerCardState.correct
                              ? HcColors.ivory
                              : HcColors.sand,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------- Match the Pairs

class MatchPairsRenderer extends StatefulWidget {
  const MatchPairsRenderer({
    super.key,
    required this.challenge,
    required this.solved,
    required this.enabled,
    required this.onSubmit,
  });

  final MatchPairsChallenge challenge;
  final bool solved;
  final bool enabled;
  final ChallengeSubmit onSubmit;

  @override
  State<MatchPairsRenderer> createState() => _MatchPairsRendererState();
}

class _MatchPairsRendererState extends State<MatchPairsRenderer> {
  final Map<int, int> _matched = {};
  int? _left;
  int? _right;
  (int, int)? _wrong;
  int _mistakes = 0;
  Timer? _clearWrong;

  @override
  void dispose() {
    _clearWrong?.cancel();
    super.dispose();
  }

  void _pick({int? left, int? right}) {
    HapticFeedback.selectionClick();
    setState(() {
      _wrong = null;
      if (left != null) _left = _left == left ? null : left;
      if (right != null) _right = _right == right ? null : right;
    });
    final l = _left, r = _right;
    if (l == null || r == null) return;
    if (widget.challenge.isPair(l, r)) {
      HapticFeedback.lightImpact();
      setState(() {
        _matched[l] = r;
        _left = _right = null;
      });
      if (_matched.length == widget.challenge.pairs.length) {
        widget.onSubmit(MatchAnswer(Map.of(_matched)));
      }
    } else {
      setState(() {
        _wrong = (l, r);
        _mistakes++;
        _left = _right = null;
      });
      _clearWrong?.cancel();
      _clearWrong = Timer(const Duration(milliseconds: 750), () {
        if (mounted) setState(() => _wrong = null);
      });
    }
  }

  AnswerCardState _stateFor({required bool isLeft, required int i}) {
    final done =
        widget.solved ||
        (isLeft ? _matched.containsKey(i) : _matched.containsValue(i));
    if (done) return AnswerCardState.correct;
    final wrong = _wrong;
    if (wrong != null && (isLeft ? wrong.$1 == i : wrong.$2 == i)) {
      return AnswerCardState.incorrect;
    }
    final selected = isLeft ? _left == i : _right == i;
    return selected ? AnswerCardState.selected : AnswerCardState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final pairs = widget.challenge.pairs;
    final rightOrder = widget.challenge.rightDisplayOrder;
    final canTap = widget.enabled && !widget.solved;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var row = 0; row < pairs.length; row++) ...[
          if (row > 0) const SizedBox(height: HcSpace.sm),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _tile(isLeft: true, i: row, canTap: canTap)),
                const SizedBox(width: HcSpace.sm),
                Expanded(
                  child: _tile(
                    isLeft: false,
                    i: rightOrder[row],
                    canTap: canTap,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (!widget.solved) ...[
          const SizedBox(height: HcSpace.sm),
          Text(
            '${_matched.length} of ${pairs.length} matched',
            style: HcText.caption,
            textAlign: TextAlign.center,
          ),
        ],
        if (_mistakes > 0 && !widget.solved && _wrong != null)
          _RetryMessage(
            attempt: _mistakes,
            message: 'Not a pair. Try another card; there’s no penalty.',
          ),
      ],
    );
  }

  Widget _tile({required bool isLeft, required int i, required bool canTap}) {
    final pair = widget.challenge.pairs[i];
    final state = _stateFor(isLeft: isLeft, i: i);
    return _PlayTile(
      label: isLeft ? pair.left : pair.right,
      state: state,
      onTap:
          canTap && state != AnswerCardState.correct
              ? () => isLeft ? _pick(left: i) : _pick(right: i)
              : null,
    );
  }
}

// ----------------------------------------------------------- Find the Clue

class FindClueRenderer extends StatefulWidget {
  const FindClueRenderer({
    super.key,
    required this.challenge,
    required this.solved,
    required this.enabled,
    required this.onSubmit,
  });

  final FindClueChallenge challenge;
  final bool solved;
  final bool enabled;
  final ChallengeSubmit onSubmit;

  @override
  State<FindClueRenderer> createState() => _FindClueRendererState();
}

class _FindClueRendererState extends State<FindClueRenderer> {
  final Set<int> _wrong = {};

  Future<void> _pick(int i) async {
    HapticFeedback.selectionClick();
    final ok = await widget.onSubmit(ChoiceAnswer(i));
    if (mounted && ok == false) setState(() => _wrong.add(i));
  }

  @override
  Widget build(BuildContext context) {
    final choices = widget.challenge.choices;
    final canTap = widget.enabled && !widget.solved;
    final lastWrong = _wrong.isEmpty ? null : choices[_wrong.last];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < choices.length; i++) ...[
              if (i > 0) const SizedBox(width: HcSpace.sm),
              Expanded(
                child: _PictureCard(
                  letter: String.fromCharCode(65 + i),
                  image: choices[i].image,
                  name: choices[i].name,
                  state:
                      widget.solved && i == widget.challenge.correctIndex
                          ? AnswerCardState.correct
                          : _wrong.contains(i)
                          ? AnswerCardState.incorrect
                          : widget.solved
                          ? AnswerCardState.disabled
                          : AnswerCardState.idle,
                  onTap: canTap && !_wrong.contains(i) ? () => _pick(i) : null,
                ),
              ),
            ],
          ],
        ),
        if (lastWrong != null && !widget.solved)
          _RetryMessage(
            attempt: _wrong.length,
            message: 'That’s ${lastWrong.name}. Look at the clue again.',
          ),
      ],
    );
  }
}

class _PictureCard extends StatelessWidget {
  const _PictureCard({
    required this.letter,
    required this.image,
    required this.name,
    required this.state,
    this.onTap,
  });

  final String letter;
  final String image;
  final String name;
  final AnswerCardState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Names stay hidden until a card is ruled out or the riddle is solved,
    // so the picture is the clue. Screen readers always hear the name.
    final reveal =
        state == AnswerCardState.correct || state == AnswerCardState.incorrect;
    final border = switch (state) {
      AnswerCardState.correct => HcColors.goldLight,
      AnswerCardState.incorrect => HcColors.error,
      AnswerCardState.disabled => HcColors.goldHairline.withValues(alpha: .4),
      _ => HcColors.goldHairline,
    };
    return Semantics(
      button: onTap != null,
      label:
          'Picture $letter, $name'
          '${state == AnswerCardState.correct ? ', correct' : ''}'
          '${state == AnswerCardState.incorrect ? ', not this one' : ''}',
      excludeSemantics: true,
      child: AnimatedOpacity(
        duration: HcMotion.of(context, HcMotion.fast),
        opacity:
            state == AnswerCardState.incorrect ||
                    state == AnswerCardState.disabled
                ? .5
                : 1,
        child: AnimatedContainer(
          duration: HcMotion.of(context, HcMotion.fast),
          decoration: BoxDecoration(
            color: HcColors.plum,
            borderRadius: BorderRadius.circular(HcRadii.field),
            border: Border.all(
              color: border,
              width: state == AnswerCardState.correct ? 2 : 1,
            ),
            boxShadow:
                state == AnswerCardState.correct
                    ? [
                      BoxShadow(
                        color: HcColors.gold.withValues(alpha: .35),
                        blurRadius: 18,
                      ),
                    ]
                    : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(HcRadii.field),
              onTap: onTap,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(HcRadii.field - 1),
                    ),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Image.asset(
                        image,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.high,
                        errorBuilder:
                            (_, __, ___) =>
                                const ColoredBox(color: HcColors.plumDeep),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: HcSpace.sm,
                    ),
                    child: Text(
                      reveal ? name : letter,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: HcText.caption.copyWith(
                        color:
                            state == AnswerCardState.correct
                                ? HcColors.goldLight
                                : HcColors.sand,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------- Put It in Order

class OrderRenderer extends StatefulWidget {
  const OrderRenderer({
    super.key,
    required this.challenge,
    required this.solved,
    required this.enabled,
    required this.onSubmit,
  });

  final OrderChallenge challenge;
  final bool solved;
  final bool enabled;
  final ChallengeSubmit onSubmit;

  @override
  State<OrderRenderer> createState() => _OrderRendererState();
}

class _OrderRendererState extends State<OrderRenderer> {
  final List<int> _picked = [];
  int _tries = 0;
  int? _lastCorrect;

  Future<void> _tap(int item) async {
    HapticFeedback.selectionClick();
    setState(() {
      if (_picked.contains(item)) {
        _picked.remove(item);
      } else {
        _picked.add(item);
      }
    });
    if (_picked.length != widget.challenge.items.length) return;
    final attempt = List.of(_picked);
    final ok = await widget.onSubmit(OrderAnswer(attempt));
    if (!mounted) return;
    if (ok == false) {
      setState(() {
        _tries++;
        _lastCorrect = widget.challenge.correctPositions(attempt);
        _picked.clear();
      });
    } else if (ok == null) {
      setState(_picked.clear);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.challenge.items;
    // Solved: show the true order. Otherwise the shuffled display order.
    final order =
        widget.solved
            ? [for (var i = 0; i < items.length; i++) i]
            : widget.challenge.displayOrder;
    final canTap = widget.enabled && !widget.solved;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var k = 0; k < order.length; k++) ...[
          if (k > 0) const SizedBox(height: HcSpace.sm),
          Builder(
            builder: (context) {
              final item = order[k];
              final pos = widget.solved ? item : _picked.indexOf(item);
              return AnswerOptionCard(
                letter: pos >= 0 ? '${pos + 1}' : '•',
                label: items[item],
                state:
                    widget.solved
                        ? AnswerCardState.correct
                        : pos >= 0
                        ? AnswerCardState.selected
                        : AnswerCardState.idle,
                onTap: canTap ? () => _tap(item) : null,
              );
            },
          ),
        ],
        if (canTap && _picked.isNotEmpty)
          Align(
            child: TextButton.icon(
              onPressed: () => setState(_picked.clear),
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: const Text('Reset order'),
            ),
          ),
        if (_tries > 0 && !widget.solved && _lastCorrect != null)
          _RetryMessage(
            attempt: _tries,
            message:
                '$_lastCorrect of ${items.length} were in the right place. '
                'Try again!',
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Map Hunt

class MapHuntRenderer extends StatefulWidget {
  const MapHuntRenderer({
    super.key,
    required this.challenge,
    required this.solved,
    required this.enabled,
    required this.onSubmit,
  });

  final MapHuntChallenge challenge;
  final bool solved;
  final bool enabled;
  final ChallengeSubmit onSubmit;

  /// Visible slice of the tall map (0..1 of its height) holding all pins.
  static const double _top = 0.08, _bottom = 0.86;
  static const double _imageAspect = 941 / 1672;

  @override
  State<MapHuntRenderer> createState() => _MapHuntRendererState();
}

class _MapHuntRendererState extends State<MapHuntRenderer> {
  final List<String> _wrong = [];

  Future<void> _tap(String locationId) async {
    final ok = await widget.onSubmit(MapAnswer(locationId));
    if (mounted && ok == false) setState(() => _wrong.add(locationId));
  }

  @override
  Widget build(BuildContext context) {
    const visible = MapHuntRenderer._bottom - MapHuntRenderer._top;
    final canTap = widget.enabled && !widget.solved;
    final lastWrong =
        _wrong.isEmpty ? null : CairoLocations.byId(_wrong.last)?.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(HcRadii.card),
          child: AspectRatio(
            aspectRatio: MapHuntRenderer._imageAspect / visible,
            child: LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth;
                final h = w / MapHuntRenderer._imageAspect;
                final dy = -MapHuntRenderer._top * h;
                return Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      left: 0,
                      top: dy,
                      width: w,
                      height: h,
                      child: Image.asset(
                        CairoLocations.mapImageAsset,
                        fit: BoxFit.fill,
                        errorBuilder:
                            (_, __, ___) =>
                                const ColoredBox(color: HcColors.plumDeep),
                      ),
                    ),
                    for (final (i, l) in CairoLocations.all.indexed)
                      if (CairoLocations.mapPositions[l.id] case final pos?)
                        Positioned(
                          left: pos.dx * w - 32,
                          top: pos.dy * h + dy - 32,
                          child: AnimatedOpacity(
                            duration: HcMotion.of(context, HcMotion.fast),
                            opacity:
                                _wrong.contains(l.id) ||
                                        (widget.solved &&
                                            l.id !=
                                                widget
                                                    .challenge
                                                    .targetLocationId)
                                    ? .3
                                    : 1,
                            child: IgnorePointer(
                              ignoring: !canTap || _wrong.contains(l.id),
                              child: MapLocationMarker(
                                key: ValueKey('map-pin-${l.id}'),
                                location: l,
                                staggerIndex: i,
                                highlighted:
                                    widget.solved &&
                                    l.id == widget.challenge.targetLocationId,
                                onTap: () => _tap(l.id),
                              ),
                            ),
                          ),
                        ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: HcSpace.sm),
        Text(
          'This is the illustrated Hidden Cairo map, not live GPS.',
          style: HcText.caption,
          textAlign: TextAlign.center,
        ),
        if (lastWrong != null && !widget.solved)
          _RetryMessage(
            attempt: _wrong.length,
            message: 'That pin is $lastWrong. Keep looking!',
          ),
      ],
    );
  }
}
