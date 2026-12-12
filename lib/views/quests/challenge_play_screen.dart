import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/quest_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/quests/quest.dart';
import '../../models/quests/quest_progress.dart';
import 'quest_navigation.dart';
import 'widgets/challenge_renderers.dart';
import 'widgets/quest_widgets.dart';

/// Member 3 interactive challenge host (`/quests/play`): one screen that
/// renders Spot the Detail, Match the Pairs, Find the Clue, Put It in Order
/// and Map Hunt from the step's data. Quick Choice and Photo Hunt keep
/// their own pages. Grading and saving happen in [QuestController].
class ChallengePlayScreen extends StatelessWidget {
  const ChallengePlayScreen({super.key, required this.questId});
  final String questId;

  Future<bool?> _submit(
    BuildContext context,
    QuestStep step,
    ChallengeAnswer answer,
  ) async {
    try {
      final r = await QuestScope.read(
        context,
      ).submitChallenge(questId, step.id, answer);
      if (r.correct) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
      return r.correct;
    } on AppException catch (e) {
      if (context.mounted) HcFeedback.error(context, e.message);
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.quests;
    final quest = c.questById(questId);
    final progress = c.progressFor(questId);
    final step = c.currentStep(questId);
    final challenge = step?.challenge;
    if (quest == null ||
        progress == null ||
        step == null ||
        challenge == null ||
        challenge is QuizChallenge ||
        challenge is PhotoChallenge) {
      return const QuestMissingView(
        message: 'This challenge isn’t available. Return to the quest details.',
      );
    }
    final result = progress.resultFor(step.id);
    final solved = result.outcome == StepOutcome.success;
    final busy = c.isBusy('challenge:${quest.id}/${step.id}');

    return QuestScaffold(
      title: quest.title,
      closeIcon: true,
      bottom:
          solved
              ? HcButton(
                label: 'Continue',
                trailingArrow: true,
                onPressed:
                    () => QuestNav.replaceWithCurrent(context, c, questId),
              )
              : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          HcSpace.lg,
          HcSpace.sm,
          HcSpace.lg,
          HcSpace.lg,
        ),
        children: [
          QuestStepIndicator(
            current: progress.currentStepIndex + 1,
            total: quest.steps.length,
          ),
          const SizedBox(height: HcSpace.md),
          Center(child: QuestMechanicChip(type: challenge.type)),
          const SizedBox(height: HcSpace.sm),
          Text(
            challenge.prompt,
            style: HcText.headline.copyWith(fontSize: 20),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: HcSpace.md),
          HcEntrance(
            child: buildChallengeRenderer(
              challenge: challenge,
              solved: solved,
              enabled: !busy,
              onSubmit: (a) => _submit(context, step, a),
            ),
          ),
          const SizedBox(height: HcSpace.md),
          AnimatedSwitcher(
            duration: HcMotion.of(context, HcMotion.medium),
            child:
                solved
                    ? HcInlineMessage(
                      key: const ValueKey('solved'),
                      kind: HcFeedbackKind.success,
                      message:
                          '${questSuccessTitle(challenge.type)} '
                          'A discovery is waiting for you.',
                    )
                    : step.clue.hint != null
                    ? QuestHint(
                      key: const ValueKey('hint'),
                      hint: step.clue.hint!,
                      revealed: result.hintUsed,
                      onReveal: () async {
                        try {
                          await QuestScope.read(
                            context,
                          ).markHintUsed(questId, step.id);
                        } on AppException catch (_) {
                          // Cosmetic; the hint is already visible.
                        }
                      },
                    )
                    : const SizedBox.shrink(),
          ),
          if (!solved) ...[
            const SizedBox(height: HcSpace.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.format_quote_rounded,
                  size: 16,
                  color: HcColors.sandMuted,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    step.clue.text,
                    style: HcText.caption,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
