import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/quest_controller.dart';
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
import 'widgets/quest_widgets.dart';

/// Page 4 (Member 3): Quiz Challenge, shown as "Quick Choice": an
/// occasional, friendly check with 2–3 options, validated against its
/// explicit correct answer. Wrong answers can be retried with no penalty.
class QuizChallengeScreen extends StatefulWidget {
  const QuizChallengeScreen({super.key, required this.questId});
  final String questId;

  @override
  State<QuizChallengeScreen> createState() => _QuizChallengeScreenState();
}

class _QuizChallengeScreenState extends State<QuizChallengeScreen> {
  int? _selected;
  ChallengeResult? _result;

  Future<void> _submit(QuestStep step) async {
    if (_selected == null) {
      HcFeedback.show(context, 'Choose an answer first.');
      return;
    }
    try {
      final r = await QuestScope.read(
        context,
      ).submitQuizAnswer(widget.questId, step.id, _selected);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _result = r);
    } on AppException catch (e) {
      if (mounted) HcFeedback.error(context, e.message);
    }
  }

  void _retry() {
    HapticFeedback.selectionClick();
    setState(() {
      _selected = null;
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.quests;
    final quest = c.questById(widget.questId);
    final progress = c.progressFor(widget.questId);
    final step = c.currentStep(widget.questId);
    final challenge = step?.challenge;
    if (quest == null ||
        progress == null ||
        step == null ||
        challenge is! QuizChallenge) {
      return const QuestMissingView(
        message: 'This question isn’t available. Return to the quest details.',
      );
    }
    final saved = progress.resultFor(step.id);
    // Revisiting a solved question shows the saved success, never a re-quiz.
    final solved = saved.outcome == StepOutcome.success;
    final selected = solved ? saved.selectedOptionIndex : _selected;
    final answered = solved || _result != null;
    final correct = solved || (_result?.correct ?? false);
    final busy = c.isBusy('challenge:${quest.id}/${step.id}');
    final stepNo = progress.currentStepIndex + 1;

    AnswerCardState stateFor(int i) {
      if (!answered) {
        return i == selected ? AnswerCardState.selected : AnswerCardState.idle;
      }
      if (i == selected) {
        return correct ? AnswerCardState.correct : AnswerCardState.incorrect;
      }
      return AnswerCardState.disabled;
    }

    final Widget bottom;
    if (!answered) {
      bottom = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected == null)
            Padding(
              padding: const EdgeInsets.only(bottom: HcSpace.sm),
              child: Text(
                'Select an answer to continue',
                style: HcText.caption,
              ),
            ),
          HcButton(
            label: 'Check answer',
            loading: busy,
            onPressed: selected == null ? null : () => _submit(step),
          ),
        ],
      );
    } else if (correct) {
      bottom = HcButton(
        label: 'Continue',
        trailingArrow: true,
        onPressed: () => QuestNav.replaceWithCurrent(context, c, quest.id),
      );
    } else {
      bottom = HcButton(
        label: 'Try again',
        icon: Icons.replay_rounded,
        variant: HcButtonVariant.outline,
        onPressed: _retry,
      );
    }

    return QuestScaffold(
      title: 'Quest',
      closeIcon: true,
      bottom: bottom,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          HcSpace.lg,
          HcSpace.sm,
          HcSpace.lg,
          HcSpace.lg,
        ),
        children: [
          QuestStepIndicator(current: stepNo, total: quest.steps.length),
          const SizedBox(height: HcSpace.md),
          QuestArchFrame(
            child: Column(
              children: [
                QuestMechanicChip(type: challenge.type),
                const SizedBox(height: HcSpace.md),
                Text(
                  challenge.question,
                  style: HcText.headline.copyWith(fontSize: 21),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: HcSpace.lg),
                for (var i = 0; i < challenge.options.length; i++) ...[
                  if (i > 0) const SizedBox(height: HcSpace.sm + 2),
                  AnswerOptionCard(
                    letter: String.fromCharCode(65 + i),
                    label: challenge.options[i],
                    state: stateFor(i),
                    onTap:
                        answered
                            ? null
                            : () {
                              HapticFeedback.selectionClick();
                              setState(() => _selected = i);
                            },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: HcSpace.md),
          AnimatedSwitcher(
            duration: HcMotion.of(context, HcMotion.medium),
            child:
                !answered
                    ? _ClueRecap(
                      key: const ValueKey('clue'),
                      clue: step.clue.text,
                    )
                    : correct
                    ? const HcInlineMessage(
                      key: ValueKey('correct'),
                      kind: HcFeedbackKind.success,
                      message: 'Correct! A discovery is waiting for you.',
                    )
                    : HcInlineMessage(
                      key: ValueKey('wrong-${_result?.attempts}'),
                      message:
                          'Not quite. Try the other option; there’s no '
                          'penalty.',
                    ),
          ),
          if (!answered && step.clue.hint != null) ...[
            const SizedBox(height: HcSpace.sm),
            QuestHint(
              hint: step.clue.hint!,
              revealed: saved.hintUsed,
              onReveal: () async {
                try {
                  await QuestScope.read(
                    context,
                  ).markHintUsed(widget.questId, step.id);
                } on AppException catch (_) {
                  // Cosmetic; the hint is already visible.
                }
              },
            ),
          ],
          if (answered && !correct) ...[
            const SizedBox(height: HcSpace.md),
            _ClueRecap(clue: step.clue.text),
          ],
        ],
      ),
    );
  }
}

class _ClueRecap extends StatelessWidget {
  const _ClueRecap({super.key, required this.clue});
  final String clue;

  @override
  Widget build(BuildContext context) => HcCard(
    padding: const EdgeInsets.all(HcSpace.md),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.auto_stories_outlined, size: 20, color: HcColors.gold),
        const SizedBox(width: HcSpace.sm),
        Expanded(child: Text(clue, style: HcText.label)),
      ],
    ),
  );
}
