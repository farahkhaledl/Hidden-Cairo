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
import 'quest_navigation.dart';
import 'widgets/quest_widgets.dart';

/// Page 3 (Member 3): Clue Screen — a short, visual mission card for the
/// current step: landmark picture, one-line clue, the mechanic coming up,
/// and a tap-to-reveal hint. Nothing to type; the challenge is the puzzle.
class ClueScreen extends StatelessWidget {
  const ClueScreen({super.key, required this.questId});
  final String questId;

  Future<void> _revealHint(BuildContext context, QuestStep step) async {
    HapticFeedback.selectionClick();
    try {
      await QuestScope.read(context).markHintUsed(questId, step.id);
    } on AppException catch (_) {
      // Hint tracking is cosmetic; the hint stays visible either way.
    }
  }

  Future<void> _continue(BuildContext context, QuestStep step) async {
    final c = QuestScope.read(context);
    try {
      await c.solveClue(questId, step.id);
      if (!context.mounted) return;
      HapticFeedback.lightImpact();
      await QuestNav.replaceWithCurrent(context, c, questId);
    } on AppException catch (e) {
      if (context.mounted) HcFeedback.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.quests;
    final quest = c.questById(questId);
    final progress = c.progressFor(questId);
    final step = c.currentStep(questId);
    if (quest == null || progress == null || step == null) {
      return const QuestMissingView(
        message: 'Start this quest from its details page to see the clue.',
      );
    }
    final result = progress.resultFor(step.id);
    final stepNo = progress.currentStepIndex + 1;
    final type = step.challenge.type;

    return QuestScaffold(
      title: quest.title,
      closeIcon: true,
      bottom: HcButton(
        label: 'Start: ${type.label}',
        trailingArrow: true,
        loading: c.isBusy('clue:${quest.id}/${step.id}'),
        onPressed: () => _continue(context, step),
      ),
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
          HcEntrance(child: QuestImage(quest: quest, aspectRatio: 16 / 9)),
          const SizedBox(height: HcSpace.md),
          HcEntrance(
            index: 1,
            child: QuestArchFrame(
              child: Column(
                children: [
                  Text(
                    'CLUE ${stepNo.toString().padLeft(2, '0')}',
                    style: HcText.eyebrow,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    step.title,
                    style: HcText.headline,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: HcSpace.md),
                  Text(
                    '“${step.clue.text}”',
                    style: HcText.bodyStrong.copyWith(
                      fontSize: 17,
                      height: 1.45,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: HcSpace.md),
                  QuestMechanicChip(type: type),
                  const SizedBox(height: 6),
                  Text(
                    type.howTo,
                    style: HcText.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          if (step.clue.hint != null) ...[
            const SizedBox(height: HcSpace.md),
            QuestHint(
              hint: step.clue.hint!,
              revealed: result.hintUsed,
              onReveal: () => _revealHint(context, step),
            ),
          ],
          if (result.clueSolved) ...[
            const SizedBox(height: HcSpace.sm),
            const Center(
              child: QuestChip(
                label: 'Clue read',
                icon: Icons.check_circle_rounded,
                color: HcColors.success,
                filled: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
