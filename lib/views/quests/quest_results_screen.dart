import 'package:flutter/material.dart';

import '../../controllers/quest_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/routing/app_router.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/quests/quest.dart';
import '../../models/quests/quest_progress.dart';
import 'quest_navigation.dart';
import 'widgets/quest_widgets.dart';

/// Page 7 (Member 3): Quest Results — derived entirely from saved progress.
class QuestResultsScreen extends StatelessWidget {
  const QuestResultsScreen({super.key, required this.questId});
  final String questId;

  Future<void> _retryReward(BuildContext context) async {
    try {
      final xp = await QuestScope.read(context).retryReward(questId);
      if (!context.mounted) return;
      if (xp > 0) {
        HcFeedback.success(context, '+$xp XP recorded.');
      } else {
        HcFeedback.error(
          context,
          'Still couldn’t record your XP. Try again later.',
        );
      }
    } on AppException catch (e) {
      if (context.mounted) HcFeedback.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.quests;
    final quest = c.questById(questId);
    if (quest == null) return const QuestMissingView();
    final progress = c.progressFor(questId);
    final completed = progress?.isCompleted ?? false;
    final doneCount = c.completedStepCount(questId);
    final location = quest.location;
    final canOpenLocation =
        location != null && AppRouter.isRegistered(AppRoutes.locationDetails);
    // Discoveries are the verified facts unlocked by finished steps.
    final discoveries = [
      for (final s in quest.steps)
        if (progress?.resultFor(s.id).outcome.isDone ?? false)
          if (quest.factFor(s) case final fact?) (s, fact),
    ];
    final photosSubmitted =
        quest.steps
            .where((s) => progress?.resultFor(s.id).photoPath != null)
            .length;

    return QuestScaffold(
      title: 'Quest Results',
      actions: [
        IconButton(
          tooltip: 'Home',
          icon: const Icon(Icons.home_rounded, color: HcColors.gold),
          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
        ),
      ],
      skylineHeight: .3,
      ambience: 1.6,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!completed)
            Padding(
              padding: const EdgeInsets.only(bottom: HcSpace.sm),
              child: HcButton(
                label: progress == null ? 'Start quest' : 'Continue quest',
                trailingArrow: true,
                onPressed: () async {
                  final ctrl = QuestScope.read(context);
                  try {
                    await ctrl.startQuest(questId);
                    if (context.mounted) {
                      await QuestNav.replaceWithCurrent(context, ctrl, questId);
                    }
                  } on AppException catch (e) {
                    if (context.mounted) HcFeedback.error(context, e.message);
                  }
                },
              ),
            ),
          // Member 4: the finished quest discovered this landmark.
          if (completed &&
              location != null &&
              AppRouter.isRegistered(AppRoutes.discoveryDetails))
            Padding(
              padding: const EdgeInsets.only(bottom: HcSpace.sm),
              child: HcButton(
                label: 'View Discovery',
                icon: Icons.verified_outlined,
                variant: HcButtonVariant.gold,
                trailingArrow: true,
                onPressed:
                    () => Navigator.of(context).pushNamed(
                      AppRoutes.discoveryDetails,
                      arguments: location.id,
                    ),
              ),
            ),
          if (completed)
            Padding(
              padding: const EdgeInsets.only(bottom: HcSpace.sm),
              child: HcButton(
                label: 'Back to Home',
                icon: Icons.home_rounded,
                variant:
                    (location != null &&
                            AppRouter.isRegistered(AppRoutes.discoveryDetails))
                        ? HcButtonVariant.outline
                        : HcButtonVariant.gold,
                onPressed:
                    () => Navigator.of(context).popUntil((r) => r.isFirst),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: HcButton(
                  label: 'All quests',
                  variant: HcButtonVariant.outline,
                  onPressed: () => QuestNav.backToQuests(context),
                ),
              ),
              if (canOpenLocation) ...[
                const SizedBox(width: HcSpace.sm),
                Expanded(
                  child: HcButton(
                    label: 'Landmark',
                    icon: Icons.place_outlined,
                    variant: HcButtonVariant.outline,
                    onPressed:
                        () => Navigator.of(context).pushNamed(
                          AppRoutes.locationDetails,
                          arguments: location,
                        ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          HcSpace.lg,
          HcSpace.sm,
          HcSpace.lg,
          HcSpace.lg,
        ),
        children: [
          Center(
            child: HcEntrance(
              child: QuestEmblem(
                icon:
                    completed
                        ? Icons.emoji_events_rounded
                        : Icons.hourglass_top_rounded,
                color: completed ? HcColors.goldLight : HcColors.warning,
              ),
            ),
          ),
          const SizedBox(height: HcSpace.md),
          HcEntrance(
            index: 1,
            child: Text(
              completed ? 'Quest Complete' : 'Quest in Progress',
              style: HcText.brand.copyWith(fontSize: 38),
              textAlign: TextAlign.center,
            ),
          ),
          HcEntrance(
            index: 2,
            child: Text(
              '${quest.title} · ${quest.locationName}',
              style: HcText.body,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: HcSpace.lg),
          HcEntrance(
            index: 3,
            child: _RewardCard(
              quest: quest,
              progress: progress,
              busy: c.isBusy('reward:$questId'),
              onRetry: () => _retryReward(context),
            ),
          ),
          const SizedBox(height: HcSpace.md),
          HcEntrance(
            index: 4,
            child: Row(
              children: [
                Expanded(
                  child: _StatTile(
                    value: '$doneCount/${quest.steps.length}',
                    label: 'Steps done',
                  ),
                ),
                const SizedBox(width: HcSpace.sm),
                Expanded(
                  child: _StatTile(
                    value: '${discoveries.length}',
                    label: 'Discoveries',
                  ),
                ),
                const SizedBox(width: HcSpace.sm),
                Expanded(
                  child: _StatTile(
                    value: '$photosSubmitted/${quest.photoStepCount}',
                    label: 'Photos',
                  ),
                ),
              ],
            ),
          ),
          const HcSectionLabel('Your journey'),
          HcEntrance(
            index: 5,
            child: HcCard(
              padding: const EdgeInsets.symmetric(
                horizontal: HcSpace.md,
                vertical: HcSpace.xs,
              ),
              child: Column(
                children: [
                  for (var i = 0; i < quest.steps.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _StepSummaryRow(
                      step: quest.steps[i],
                      result: progress?.resultFor(quest.steps[i].id),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (discoveries.isNotEmpty) ...[
            const HcSectionLabel('Discoveries unlocked'),
            HcEntrance(
              index: 6,
              child: Column(
                children: [
                  for (final (step, fact) in discoveries) ...[
                    QuestDiscoveryCard(title: step.title, fact: fact),
                    const SizedBox(height: HcSpace.sm),
                  ],
                ],
              ),
            ),
          ],
          if (progress != null) ...[
            const SizedBox(height: HcSpace.md),
            Text(
              completed && progress.completedAt != null
                  ? 'Completed ${HcDateFormat.long(progress.completedAt!)}'
                  : 'Started ${HcDateFormat.long(progress.startedAt)}',
              style: HcText.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.quest,
    required this.progress,
    required this.busy,
    required this.onRetry,
  });

  final Quest quest;
  final QuestProgress? progress;
  final bool busy;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final completed = progress?.isCompleted ?? false;
    final granted = progress?.xpGranted ?? false;
    return HcCard(
      translucent: true,
      blur: false,
      child: Column(
        children: [
          if (granted) ...[
            QuestXpPill(xp: quest.xpReward, large: true),
            const SizedBox(height: HcSpace.sm),
            Text('Added to your explorer level', style: HcText.caption),
          ] else if (completed) ...[
            const Icon(Icons.cloud_off_rounded, color: HcColors.warning),
            const SizedBox(height: HcSpace.sm),
            Text(
              'Your ${quest.xpReward} XP hasn’t been recorded yet.',
              style: HcText.bodyStrong,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: HcSpace.sm),
            HcButton(
              label: 'Retry reward',
              variant: HcButtonVariant.outline,
              loading: busy,
              onPressed: onRetry,
            ),
          ] else ...[
            Text('Reward: ${quest.xpReward} XP', style: HcText.bodyStrong),
            const SizedBox(height: 4),
            Text('Earned when every step is complete.', style: HcText.caption),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => HcCard(
    padding: const EdgeInsets.symmetric(vertical: HcSpace.md, horizontal: 6),
    child: Column(
      children: [
        Text(value, style: HcText.headline.copyWith(color: HcColors.goldLight)),
        const SizedBox(height: 2),
        Text(
          label,
          style: HcText.caption,
          textAlign: TextAlign.center,
          maxLines: 2,
        ),
      ],
    ),
  );
}

class _StepSummaryRow extends StatelessWidget {
  const _StepSummaryRow({required this.step, required this.result});
  final QuestStep step;
  final StepResult? result;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final outcome = r?.outcome ?? StepOutcome.notStarted;
    final (icon, color, text) = switch (outcome) {
      StepOutcome.success => (
        Icons.check_circle_rounded,
        HcColors.success,
        r!.attempts <= 1
            ? 'Solved first try${r.hintUsed ? ' · hint used' : ''}'
            : 'Solved after ${r.attempts} tries',
      ),
      StepOutcome.pendingReview => (
        Icons.schedule_rounded,
        HcColors.warning,
        'Photo submitted · pending review',
      ),
      StepOutcome.failed => (
        Icons.replay_rounded,
        HcColors.error,
        'Not solved yet',
      ),
      StepOutcome.notStarted => (
        Icons.circle_outlined,
        HcColors.sandMuted,
        step.challenge.type.label,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(
            questChallengeIcon(step.challenge.type),
            size: 20,
            color: HcColors.gold,
          ),
          const SizedBox(width: HcSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.title, style: HcText.bodyStrong),
                Text(text, style: HcText.caption),
              ],
            ),
          ),
          Icon(icon, color: color, size: 22),
        ],
      ),
    );
  }
}
