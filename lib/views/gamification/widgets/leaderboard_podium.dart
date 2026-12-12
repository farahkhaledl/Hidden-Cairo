import 'package:flutter/material.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../core/widgets/winged_avatar.dart';
import '../../../models/gamification/leaderboard_entry.dart';

/// Top-3 explorer podium rendered at the top of [LeaderboardScreen].
class LeaderboardPodium extends StatelessWidget {
  const LeaderboardPodium({super.key, required this.topThree});

  final List<LeaderboardEntry> topThree;

  @override
  Widget build(BuildContext context) {
    if (topThree.isEmpty) return const SizedBox.shrink();

    final first = topThree[0];
    final second = topThree.length > 1 ? topThree[1] : null;
    final third = topThree.length > 2 ? topThree[2] : null;

    return HcCard(
      translucent: true,
      blur: false,
      padding: const EdgeInsets.fromLTRB(
        HcSpace.md,
        HcSpace.lg,
        HcSpace.md,
        HcSpace.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child:
                second == null
                    ? const SizedBox.shrink()
                    : _PodiumSlot(
                      entry: second,
                      rankColor: const Color(0xFFC4CED4),
                      avatarSize: 52,
                      barHeight: 54,
                    ),
          ),
          const SizedBox(width: HcSpace.sm),
          Expanded(
            child: _PodiumSlot(
              entry: first,
              rankColor: HcColors.gold,
              avatarSize: 64,
              barHeight: 74,
            ),
          ),
          const SizedBox(width: HcSpace.sm),
          Expanded(
            child:
                third == null
                    ? const SizedBox.shrink()
                    : _PodiumSlot(
                      entry: third,
                      rankColor: HcColors.bronze,
                      avatarSize: 52,
                      barHeight: 42,
                    ),
          ),
        ],
      ),
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  const _PodiumSlot({
    required this.entry,
    required this.rankColor,
    required this.avatarSize,
    required this.barHeight,
  });

  final LeaderboardEntry entry;
  final Color rankColor;
  final double avatarSize;
  final double barHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        WingedAvatar(
          imageUrl: entry.avatarUrl,
          initials: entry.initials,
          size: avatarSize,
        ),
        const SizedBox(height: HcSpace.xs),
        Text(
          entry.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: HcText.bodyStrong.copyWith(
            fontSize: 13,
            color: entry.isCurrentUser ? HcColors.goldLight : HcColors.ivory,
          ),
        ),
        Text('${entry.xp} XP', style: HcText.caption),
        const SizedBox(height: HcSpace.xs),
        Container(
          height: barHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            color: rankColor.withValues(alpha: 0.18),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border: Border.all(color: rankColor.withValues(alpha: 0.65)),
          ),
          alignment: Alignment.center,
          child: Text(
            '#${entry.rank}',
            style: HcText.headline.copyWith(color: rankColor),
          ),
        ),
      ],
    );
  }
}
