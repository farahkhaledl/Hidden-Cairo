import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../controllers/gamification_scope.dart';
import '../../../core/constants/cairo_landmark_quests.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_motion.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_button.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../models/location.dart';

/// Explorer's Challenge for one of the 7 Cairo landmarks: check in for XP,
/// then answer a historical riddle. Renders nothing when Member 5's
/// `GamificationScope` is absent (keeps Member 2 isolated tests working).
class LandmarkChallengeCard extends StatefulWidget {
  const LandmarkChallengeCard({super.key, required this.location});

  final Location location;

  @override
  State<LandmarkChallengeCard> createState() => _LandmarkChallengeCardState();
}

class _LandmarkChallengeCardState extends State<LandmarkChallengeCard> {
  int? _picked;
  bool _wrong = false;

  Future<void> _run(Future<bool> Function() action, String ok) async {
    HapticFeedback.mediumImpact();
    try {
      final done = await action();
      if (mounted && done) HcFeedback.success(context, ok);
    } on AppException catch (e) {
      if (mounted) HcFeedback.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = GamificationScope.maybeOf(
      context,
      aspect: GamificationAspect.gamification,
    );
    if (scope == null) return const SizedBox.shrink();
    final g = scope.gamification;
    final loc = widget.location;
    final discovered = g.isLandmarkDiscovered(loc.id);
    final solved = g.isRiddleSolved(loc.id);
    final riddle = CairoLandmarkQuests.riddleFor(loc.id);

    return HcCard(
      blur: false,
      translucent: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.explore_rounded, color: HcColors.gold),
              const SizedBox(width: HcSpace.sm),
              Expanded(
                child: Text("EXPLORER'S CHALLENGE", style: HcText.eyebrow),
              ),
              Text(
                '${g.discoveredLandmarkIds.length}/7 discovered',
                style: HcText.caption,
              ),
            ],
          ),
          const SizedBox(height: HcSpace.md),
          if (!discovered)
            HcButton(
              label: 'Check in here (+${CairoLandmarkQuests.discoveryXp} XP)',
              icon: Icons.place_rounded,
              loading: g.isMutating,
              onPressed:
                  g.isMutating
                      ? null
                      : () => _run(
                        () => g.discoverLandmark(loc),
                        'Discovered ${loc.name}! +${CairoLandmarkQuests.discoveryXp} XP',
                      ),
            )
          else
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: HcColors.success,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  'Discovered',
                  style: HcText.label.copyWith(color: HcColors.success),
                ),
              ],
            ),
          if (discovered && riddle != null) ...[
            const SizedBox(height: HcSpace.md),
            const Divider(),
            const SizedBox(height: HcSpace.sm),
            if (solved) ...[
              Row(
                children: [
                  const Icon(
                    Icons.psychology_rounded,
                    color: HcColors.success,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Riddle solved',
                    style: HcText.label.copyWith(color: HcColors.success),
                  ),
                ],
              ),
              const SizedBox(height: HcSpace.xs),
              Text(riddle.explanation, style: HcText.caption),
            ] else ...[
              Text(riddle.question, style: HcText.bodyStrong),
              const SizedBox(height: HcSpace.sm),
              for (var i = 0; i < riddle.options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: HcSpace.xs),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(HcRadii.field),
                      onTap:
                          g.isMutating
                              ? null
                              : () async {
                                setState(() {
                                  _picked = i;
                                  _wrong = i != riddle.correctIndex;
                                });
                                if (i == riddle.correctIndex) {
                                  await _run(
                                    () => g.solveLandmarkRiddle(
                                      loc,
                                      xpReward: riddle.xpReward,
                                    ),
                                    'Correct! +${riddle.xpReward} XP',
                                  );
                                } else {
                                  HapticFeedback.heavyImpact();
                                }
                              },
                      child: AnimatedContainer(
                        duration: HcMotion.of(context, HcMotion.fast),
                        padding: const EdgeInsets.all(HcSpace.md),
                        decoration: BoxDecoration(
                          color: HcColors.plumRaised,
                          borderRadius: BorderRadius.circular(HcRadii.field),
                          border: Border.all(
                            color:
                                _picked == i && _wrong
                                    ? HcColors.error
                                    : HcColors.goldHairline,
                          ),
                        ),
                        child: Text(riddle.options[i], style: HcText.body),
                      ),
                    ),
                  ),
                ),
              if (_wrong)
                Text(
                  'Not quite — try another answer.',
                  style: HcText.caption.copyWith(color: HcColors.error),
                ),
            ],
          ] else if (!discovered) ...[
            const SizedBox(height: HcSpace.sm),
            Text(
              'Check in to unlock this landmark\'s historical riddle.',
              style: HcText.caption,
            ),
          ],
        ],
      ),
    );
  }
}
