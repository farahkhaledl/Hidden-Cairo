import 'package:flutter/material.dart';

import '../../controllers/quest_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/routing/app_routes.dart';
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

/// Page 2 (Member 3): Quest Details — a short mission briefing, the
/// interactive objectives, reward and the Start / Continue / Results action.
class QuestDetailsScreen extends StatelessWidget {
  const QuestDetailsScreen({super.key, required this.questId});
  final String questId;

  Future<void> _primary(BuildContext context, QuestStatus status) async {
    final c = QuestScope.read(context);
    if (status == QuestStatus.completed) {
      await Navigator.of(
        context,
      ).pushNamed(AppRoutes.questResults, arguments: questId);
      return;
    }
    try {
      await c.startQuest(questId);
      if (!context.mounted) return;
      // No success snackbar: it would cover the next screen's main button.
      await QuestNav.openCurrent(context, c, questId);
    } on AppException catch (e) {
      if (context.mounted) HcFeedback.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.quests;
    final quest = c.questById(questId);
    if (quest == null) return const QuestMissingView();
    final status = c.statusFor(quest);
    final progress = c.progressFor(questId);
    final missing = c.missingPrerequisites(quest);
    final busy = c.isBusy('start:$questId');
    var i = 0;
    Widget enter(Widget w) => HcEntrance(index: i++, child: w);

    final label = switch (status) {
      QuestStatus.locked => 'Locked',
      QuestStatus.available => 'Start Quest',
      QuestStatus.inProgress => 'Continue Quest',
      QuestStatus.completed => 'View Results',
    };

    return QuestScaffold(
      title: quest.locationName,
      bottom: HcButton(
        label: label,
        icon: status == QuestStatus.locked ? Icons.lock_rounded : null,
        trailingArrow: status != QuestStatus.locked,
        loading: busy,
        onPressed:
            status == QuestStatus.locked
                ? null
                : () => _primary(context, status),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          HcSpace.lg,
          HcSpace.sm,
          HcSpace.lg,
          HcSpace.lg,
        ),
        children: [
          enter(QuestImage(quest: quest)),
          const SizedBox(height: HcSpace.md),
          enter(
            Wrap(
              spacing: HcSpace.sm,
              runSpacing: HcSpace.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                QuestStatusChip(status: status),
                QuestChip(
                  label: quest.difficulty.label,
                  icon: Icons.terrain_rounded,
                ),
                QuestXpPill(xp: quest.xpReward),
              ],
            ),
          ),
          const SizedBox(height: HcSpace.sm),
          enter(Text(quest.title, style: HcText.title)),
          enter(
            Row(
              children: [
                const Icon(
                  Icons.place_outlined,
                  size: 16,
                  color: HcColors.gold,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    quest.locationName,
                    style: HcText.label.copyWith(color: HcColors.sand),
                  ),
                ),
                const Icon(
                  Icons.schedule_rounded,
                  size: 15,
                  color: HcColors.sandMuted,
                ),
                const SizedBox(width: 4),
                Text('~${quest.estimatedMinutes} min', style: HcText.caption),
              ],
            ),
          ),
          if (status == QuestStatus.locked) ...[
            const SizedBox(height: HcSpace.md),
            enter(
              HcInlineMessage(
                kind: HcFeedbackKind.info,
                message: 'Locked. Complete “${missing.join('”, “')}” first.',
              ),
            ),
          ],
          const SizedBox(height: HcSpace.md),
          enter(
            HcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('MISSION BRIEFING', style: HcText.eyebrow),
                  const SizedBox(height: HcSpace.sm),
                  Text(quest.description, style: HcText.body),
                  const SizedBox(height: HcSpace.md),
                  Wrap(
                    spacing: HcSpace.sm,
                    runSpacing: HcSpace.sm,
                    children: [
                      for (final m in quest.mechanics)
                        QuestMechanicChip(type: m),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const HcSectionLabel('Objectives'),
          enter(
            HcCard(
              padding: const EdgeInsets.symmetric(
                horizontal: HcSpace.md,
                vertical: HcSpace.sm,
              ),
              child: Column(
                children: [
                  for (var s = 0; s < quest.steps.length; s++) ...[
                    if (s > 0) const Divider(height: 1),
                    _ObjectiveRow(
                      index: s,
                      step: quest.steps[s],
                      result: progress?.resultFor(quest.steps[s].id),
                      isCurrent:
                          status == QuestStatus.inProgress &&
                          progress?.currentStepIndex == s,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const HcSectionLabel('Reward'),
          enter(
            HcCard(
              child: Row(
                children: [
                  const Icon(
                    Icons.workspace_premium_rounded,
                    color: HcColors.goldLight,
                    size: 32,
                  ),
                  const SizedBox(width: HcSpace.md),
                  Expanded(
                    child: Text(
                      progress?.xpGranted == true
                          ? '${quest.xpReward} XP earned for this quest.'
                          : quest.photoStepCount > 0
                          ? '${quest.xpReward} XP once every step is '
                              'complete. Photos are reviewed later and don’t '
                              'hold back your reward.'
                          : '${quest.xpReward} XP once every step is '
                              'complete.',
                      style: HcText.body,
                    ),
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

class _ObjectiveRow extends StatelessWidget {
  const _ObjectiveRow({
    required this.index,
    required this.step,
    required this.result,
    required this.isCurrent,
  });

  final int index;
  final QuestStep step;
  final StepResult? result;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final outcome = result?.outcome ?? StepOutcome.notStarted;
    final (trailing, color) = switch (outcome) {
      StepOutcome.success => (Icons.check_circle_rounded, HcColors.success),
      StepOutcome.pendingReview => (Icons.schedule_rounded, HcColors.warning),
      StepOutcome.failed => (Icons.replay_rounded, HcColors.error),
      StepOutcome.notStarted => (
        isCurrent ? Icons.radio_button_checked_rounded : Icons.circle_outlined,
        isCurrent ? HcColors.goldLight : HcColors.sandMuted,
      ),
    };
    final type = step.challenge.type;
    final subtitle = switch (outcome) {
      StepOutcome.pendingReview => 'Photo submitted · pending review',
      StepOutcome.success => '${type.label} · solved',
      StepOutcome.failed => '${type.label} · try again',
      StepOutcome.notStarted => type.label,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(questChallengeIcon(type), color: HcColors.gold, size: 22),
          const SizedBox(width: HcSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${index + 1}. ${step.title}', style: HcText.bodyStrong),
                Text(subtitle, style: HcText.caption),
              ],
            ),
          ),
          Icon(trailing, color: color, size: 22),
        ],
      ),
    );
  }
}
