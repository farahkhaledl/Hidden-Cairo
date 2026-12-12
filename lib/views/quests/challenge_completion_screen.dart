import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/quest_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/quests/quest_progress.dart';
import 'quest_navigation.dart';
import 'widgets/quest_widgets.dart';

/// Page 6 (Member 3): Challenge Completion — the reward moment after a step:
/// a short celebration, the verified fact the step unlocks, progress, and
/// XP only once it is actually granted. Built from the step's saved result
/// (never assumed success).
class ChallengeCompletionScreen extends StatelessWidget {
  const ChallengeCompletionScreen({super.key, required this.args});
  final QuestStepArgs args;

  Future<void> _advance(BuildContext context) async {
    final c = QuestScope.read(context);
    try {
      final r = await c.advance(args.questId);
      if (!context.mounted) return;
      if (r.questCompleted) {
        HapticFeedback.heavyImpact();
        await Navigator.of(
          context,
        ).pushReplacementNamed(AppRoutes.questResults, arguments: args.questId);
      } else {
        await QuestNav.replaceWithCurrent(context, c, args.questId);
      }
    } on AppException catch (e) {
      if (context.mounted) HcFeedback.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.quests;
    final quest = c.questById(args.questId);
    final progress = c.progressFor(args.questId);
    final step = quest?.stepById(args.stepId);
    if (quest == null || progress == null || step == null) {
      return const QuestMissingView();
    }
    final result = progress.resultFor(step.id);
    final stepIndex = quest.steps.indexOf(step);
    final isLast = stepIndex == quest.steps.length - 1;
    final isCurrent =
        !progress.isCompleted && progress.currentStepIndex == stepIndex;
    final done = result.outcome.isDone;
    final busy = c.isBusy('advance:${quest.id}');

    if (!done) {
      return QuestScaffold(
        title: quest.title,
        closeIcon: true,
        bottom: HcButton(
          label: 'Back to challenge',
          icon: Icons.replay_rounded,
          onPressed: () => QuestNav.replaceWithCurrent(context, c, quest.id),
        ),
        body: _CenteredColumn(
          children: [
            const QuestEmblem(
              icon: Icons.hourglass_empty_rounded,
              color: HcColors.error,
            ),
            const SizedBox(height: HcSpace.lg),
            Text(
              'Not finished yet',
              style: HcText.title,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: HcSpace.sm),
            Text(
              result.outcome == StepOutcome.failed
                  ? '“${step.title}” isn’t solved yet. Have another go; '
                      'there’s no penalty.'
                  : 'Complete “${step.title}” to move on.',
              style: HcText.body,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final pending = result.outcome == StepOutcome.pendingReview;
    final detail =
        pending
            ? 'Saved for review · not automatically verified'
            : result.attempts <= 1
            ? 'Solved on the first try${result.hintUsed ? ' (hint used)' : ''}'
            : 'Solved after ${result.attempts} tries';
    final fact = quest.factFor(step);
    final completedSteps = c.completedStepCount(quest.id);

    final String label;
    final VoidCallback onPressed;
    if (progress.isCompleted) {
      label = 'View results';
      onPressed =
          () => Navigator.of(
            context,
          ).pushReplacementNamed(AppRoutes.questResults, arguments: quest.id);
    } else if (isCurrent) {
      label = isLast ? 'Finish quest' : 'Next clue';
      onPressed = () => _advance(context);
    } else {
      label = 'Continue';
      onPressed = () => QuestNav.replaceWithCurrent(context, c, quest.id);
    }

    return QuestScaffold(
      title: quest.title,
      closeIcon: true,
      skylineHeight: .3,
      ambience: 1.6,
      bottom: HcButton(
        label: label,
        trailingArrow: true,
        loading: busy,
        onPressed: onPressed,
      ),
      body: _CenteredColumn(
        children: [
          HcEntrance(
            child: QuestEmblem(
              icon:
                  pending
                      ? Icons.photo_camera_rounded
                      : questChallengeIcon(step.challenge.type),
              color: pending ? HcColors.warning : HcColors.goldLight,
            ),
          ),
          const SizedBox(height: HcSpace.lg),
          HcEntrance(
            index: 1,
            child: Text(
              questSuccessTitle(step.challenge.type),
              style: HcText.brand.copyWith(fontSize: 36),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: HcSpace.sm),
          HcEntrance(
            index: 2,
            child: Text(
              step.title,
              style: HcText.headline,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          HcEntrance(
            index: 3,
            child: Text(
              detail,
              style: HcText.body,
              textAlign: TextAlign.center,
            ),
          ),
          if (fact != null) ...[
            const SizedBox(height: HcSpace.lg),
            HcEntrance(
              index: 4,
              child: QuestDiscoveryCard(fact: fact, highlight: true),
            ),
          ],
          const SizedBox(height: HcSpace.md),
          HcEntrance(
            index: 5,
            child: HcCard(
              translucent: true,
              blur: false,
              child: Column(
                children: [
                  QuestStepIndicator(
                    current: stepIndex + 1,
                    total: quest.steps.length,
                    doneCount: completedSteps,
                  ),
                  const SizedBox(height: HcSpace.sm),
                  Text(
                    '$completedSteps of ${quest.steps.length} steps complete',
                    style: HcText.bodyStrong,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    progress.xpGranted
                        ? '${quest.xpReward} XP earned for this quest.'
                        : isLast
                        ? 'Finish the quest to earn ${quest.xpReward} XP.'
                        : '${quest.xpReward} XP when you finish every step.',
                    style: HcText.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CenteredColumn extends StatelessWidget {
  const _CenteredColumn({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder:
        (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.all(HcSpace.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: box.maxHeight - HcSpace.lg * 2,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: children,
            ),
          ),
        ),
  );
}
