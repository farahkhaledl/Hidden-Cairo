import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/gamification_scope.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/winged_avatar.dart';
import '../../models/gamification/leaderboard_entry.dart';
import 'widgets/gamification_icons.dart';
import 'widgets/leaderboard_podium.dart';

/// Page 5 (Member 5): Leaderboard — Weekly and All-Time explorer rankings,
/// top-3 podium, and current-user rank footer.
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lb = context.leaderboard;
    final entries = lb.entries;
    final me = lb.currentUserEntry;

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: GamificationVisuals.maybeBackButton(context),
        title: const Text('Leaderboard'),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CairoBackdrop(skylineHeight: .24)),
          SafeArea(
            child: Column(
              children: [
                // Period toggle (All Time vs. This Week)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    HcSpace.lg,
                    HcSpace.sm,
                    HcSpace.lg,
                    HcSpace.md,
                  ),
                  child: Row(
                    children: [
                      for (final p in [
                        LeaderboardPeriod.allTime,
                        LeaderboardPeriod.weekly,
                      ]) ...[
                        if (p == LeaderboardPeriod.weekly)
                          const SizedBox(width: HcSpace.sm),
                        Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                lb.setPeriod(p);
                              },
                              child: AnimatedContainer(
                                duration: HcMotion.of(context, HcMotion.fast),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      lb.period == p
                                          ? HcColors.gold
                                          : HcColors.plum.withValues(
                                            alpha: 0.78,
                                          ),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color:
                                        lb.period == p
                                            ? HcColors.goldLight
                                            : HcColors.goldHairline,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  p.label,
                                  style: HcText.label.copyWith(
                                    color:
                                        lb.period == p
                                            ? HcColors.plumDeep
                                            : HcColors.sand,
                                    fontWeight:
                                        lb.period == p
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                Expanded(
                  child: RefreshIndicator(
                    color: HcColors.gold,
                    backgroundColor: HcColors.plum,
                    onRefresh: lb.load,
                    child: AnimatedSwitcher(
                      duration: HcMotion.of(context, HcMotion.fast),
                      child:
                          entries.isEmpty
                              ? ListView(
                                key: ValueKey('empty:${lb.period.name}'),
                                padding: const EdgeInsets.all(HcSpace.lg),
                                children: [
                                  HcCard(
                                    translucent: true,
                                    blur: false,
                                    padding: const EdgeInsets.all(HcSpace.lg),
                                    child: Text(
                                      lb.isLoading
                                          ? 'Loading Cairo rankings...'
                                          : 'No explorers ranked yet. Earn XP to claim the #1 spot!',
                                      textAlign: TextAlign.center,
                                      style: HcText.body,
                                    ),
                                  ),
                                ],
                              )
                              : CustomScrollView(
                                key: ValueKey('list:${lb.period.name}'),
                                slivers: [
                                  SliverPadding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: HcSpace.lg,
                                    ),
                                    sliver: SliverToBoxAdapter(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          HcEntrance(
                                            index: 0,
                                            child: LeaderboardPodium(
                                              topThree: lb.podium,
                                            ),
                                          ),
                                          const HcSectionLabel('Rankings'),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SliverPadding(
                                    padding: const EdgeInsets.fromLTRB(
                                      HcSpace.lg,
                                      0,
                                      HcSpace.lg,
                                      HcSpace.lg,
                                    ),
                                    sliver: SliverList.builder(
                                      itemCount: entries.length,
                                      itemBuilder:
                                          (context, index) => Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: HcSpace.sm,
                                            ),
                                            child: _LeaderboardRow(
                                              entry: entries[index],
                                            ),
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                    ),
                  ),
                ),

                if (me != null)
                  Container(
                    padding: const EdgeInsets.fromLTRB(
                      HcSpace.lg,
                      HcSpace.sm,
                      HcSpace.lg,
                      HcSpace.md,
                    ),
                    decoration: BoxDecoration(
                      color: HcColors.plumDeep.withValues(alpha: 0.94),
                      border: const Border(
                        top: BorderSide(color: HcColors.goldHairline),
                      ),
                    ),
                    child: _LeaderboardRow(entry: me, pinnedFooter: true),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.entry, this.pinnedFooter = false});

  final LeaderboardEntry entry;
  final bool pinnedFooter;

  @override
  Widget build(BuildContext context) {
    final highlight = entry.isCurrentUser;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: HcSpace.md,
        vertical: HcSpace.sm + 2,
      ),
      decoration: BoxDecoration(
        color:
            highlight
                ? HcColors.plumRaised.withValues(alpha: 0.92)
                : HcColors.plum.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(HcRadii.field),
        border: Border.all(
          color: highlight ? HcColors.gold : HcColors.goldHairline,
          width: highlight ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '#${entry.rank}',
              style: HcText.bodyStrong.copyWith(
                color: entry.rank <= 3 ? HcColors.goldLight : HcColors.sand,
              ),
            ),
          ),
          WingedAvatar(
            imageUrl: entry.avatarUrl,
            initials: entry.initials,
            size: 38,
          ),
          const SizedBox(width: HcSpace.sm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pinnedFooter
                      ? 'Your Rank · ${entry.displayName}'
                      : entry.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HcText.bodyStrong.copyWith(
                    color: highlight ? HcColors.goldLight : HcColors.ivory,
                  ),
                ),
                Text('Level ${entry.level}', style: HcText.caption),
              ],
            ),
          ),
          Text(
            '${entry.xp} XP',
            style: HcText.bodyStrong.copyWith(color: HcColors.goldLight),
          ),
        ],
      ),
    );
  }
}
