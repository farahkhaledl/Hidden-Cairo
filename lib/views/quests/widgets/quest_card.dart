import 'package:flutter/material.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../models/quests/quest.dart';
import 'quest_widgets.dart';

/// Quest row for the Quest List: image, area, title, reward and progress.
class QuestCard extends StatelessWidget {
  const QuestCard({
    super.key,
    required this.quest,
    required this.status,
    required this.progress,
    required this.onTap,
    this.highlighted = false,
    this.lockedReason,
  });

  final Quest quest;
  final QuestStatus status;

  /// 0..1 completed steps.
  final double progress;
  final VoidCallback onTap;

  /// The explorer's active quest gets a warm glow.
  final bool highlighted;
  final String? lockedReason;

  @override
  Widget build(BuildContext context) {
    final locked = status == QuestStatus.locked;
    final image = quest.location?.image;
    return Semantics(
      button: true,
      label:
          '${quest.title}, ${quest.locationName}, ${status.label}, '
          '${quest.xpReward} XP',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HcColors.plum.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(HcRadii.card),
          border: Border.all(
            color: highlighted ? HcColors.goldLight : HcColors.goldHairline,
            width: highlighted ? 1.4 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  highlighted
                      ? HcColors.gold.withValues(alpha: 0.22)
                      : Colors.black.withValues(alpha: 0.28),
              blurRadius: highlighted ? 22 : 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(HcRadii.card),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(HcRadii.field),
                    child: SizedBox(
                      width: 84,
                      height: 104,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (image != null)
                            Image.asset(
                              image,
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.high,
                              errorBuilder:
                                  (_, __, ___) => const ColoredBox(
                                    color: HcColors.plumRaised,
                                  ),
                            )
                          else
                            const ColoredBox(color: HcColors.plumRaised),
                          if (locked)
                            const ColoredBox(
                              color: Color(0xB016101A),
                              child: Center(
                                child: Icon(
                                  Icons.lock_rounded,
                                  color: HcColors.goldLight,
                                  size: 26,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.place_outlined,
                              size: 14,
                              color: HcColors.gold,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                quest.locationName.toUpperCase(),
                                style: HcText.eyebrow.copyWith(fontSize: 10.5),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            QuestStatusChip(status: status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          quest.title,
                          style: HcText.headline.copyWith(
                            fontSize: 20,
                            color: locked ? HcColors.sand : HcColors.ivory,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          locked && lockedReason != null
                              ? lockedReason!
                              : quest.tagline,
                          style: HcText.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            QuestXpPill(xp: quest.xpReward),
                            QuestChip(
                              label: quest.difficulty.label,
                              icon: Icons.terrain_rounded,
                            ),
                            QuestChip(
                              label: '${quest.steps.length} steps',
                              icon: Icons.flag_outlined,
                            ),
                            // Visual cue of the mechanics waiting inside.
                            Tooltip(
                              message: quest.mechanics
                                  .map((m) => m.label)
                                  .join(' · '),
                              child: Semantics(
                                label:
                                    'Challenges: ${quest.mechanics.map((m) => m.label).join(', ')}',
                                excludeSemantics: true,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (final m in quest.mechanics)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                        ),
                                        child: Icon(
                                          questChallengeIcon(m),
                                          size: 16,
                                          color: HcColors.goldLight,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (status == QuestStatus.inProgress) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 5,
                              backgroundColor: HcColors.plumRaised,
                              color: HcColors.gold,
                              semanticsLabel: 'Quest progress',
                            ),
                          ),
                        ],
                      ],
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
