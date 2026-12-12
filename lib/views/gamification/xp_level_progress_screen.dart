import 'package:flutter/material.dart';

import '../../controllers/gamification_scope.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../services/xp_calculator.dart';
import 'widgets/gamification_icons.dart';
import 'widgets/level_progress_card.dart';

/// Page 2 (Member 5): XP & Level Progress — displays explorer level curve,
/// rank tiers, and a lazily-built XP transaction audit log.
class XpLevelProgressScreen extends StatelessWidget {
  const XpLevelProgressScreen({super.key});

  static const _tiers = [
    (minLevel: 1, title: 'Novice Wanderer', xp: 0),
    (minLevel: 3, title: 'Alleyway Scout', xp: 300),
    (minLevel: 5, title: 'Cairo Chronicler', xp: 1000),
    (minLevel: 8, title: 'Nile Wayfarer', xp: 2800),
    (minLevel: 12, title: 'Mamluk Scholar', xp: 6600),
    (minLevel: 16, title: 'Keeper of Cairo', xp: 12000),
  ];

  @override
  Widget build(BuildContext context) {
    final g = context.gamification;
    final info = g.levelInfo;
    final transactions = g.transactions;

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: GamificationVisuals.maybeBackButton(context),
        title: const Text('XP & Level Progress'),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CairoBackdrop(skylineHeight: .24)),
          SafeArea(
            child: RefreshIndicator(
              color: HcColors.gold,
              backgroundColor: HcColors.plum,
              onRefresh: g.load,
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      HcSpace.lg,
                      HcSpace.lg,
                      HcSpace.lg,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          HcEntrance(
                            index: 0,
                            child: LevelProgressCard(
                              levelInfo: info,
                              pinnedBadge: g.pinnedBadge,
                            ),
                          ),
                          const SizedBox(height: HcSpace.md),
                          HcEntrance(
                            index: 1,
                            child: Row(
                              children: [
                                Expanded(
                                  child: HcCard(
                                    translucent: true,
                                    blur: false,
                                    padding: const EdgeInsets.all(HcSpace.md),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'THIS WEEK',
                                          style: HcText.eyebrow,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${g.summary?.weeklyXp ?? 0} XP',
                                          style: HcText.headline,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: HcSpace.sm),
                                Expanded(
                                  child: HcCard(
                                    translucent: true,
                                    blur: false,
                                    padding: const EdgeInsets.all(HcSpace.md),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'NEXT LEVEL',
                                          style: HcText.eyebrow,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${XpCalculator.xpRequiredForLevel(info.level + 1)} XP',
                                          style: HcText.headline,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const HcSectionLabel('Explorer Rank Roadmap'),
                          HcEntrance(
                            index: 2,
                            child: HcCard(
                              translucent: true,
                              blur: false,
                              padding: const EdgeInsets.all(HcSpace.md),
                              child: Column(
                                children: [
                                  for (var i = 0; i < _tiers.length; i++) ...[
                                    if (i > 0)
                                      const Divider(height: HcSpace.md),
                                    _TierRow(
                                      minLevel: _tiers[i].minLevel,
                                      title: _tiers[i].title,
                                      xp: _tiers[i].xp,
                                      reached: info.level >= _tiers[i].minLevel,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const HcSectionLabel('Recent XP History'),
                        ],
                      ),
                    ),
                  ),
                  if (transactions.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        HcSpace.lg,
                        0,
                        HcSpace.lg,
                        HcSpace.lg,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: HcCard(
                          translucent: true,
                          blur: false,
                          padding: const EdgeInsets.all(HcSpace.lg),
                          child: Text(
                            'No XP earned yet. Discover Cairo landmarks, complete quests, or check in daily to earn XP.',
                            textAlign: TextAlign.center,
                            style: HcText.body,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        HcSpace.lg,
                        0,
                        HcSpace.lg,
                        HcSpace.lg,
                      ),
                      sliver: SliverList.builder(
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          final tx = transactions[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: HcSpace.sm),
                            child: HcCard(
                              translucent: true,
                              blur: false,
                              padding: const EdgeInsets.symmetric(
                                horizontal: HcSpace.md,
                                vertical: HcSpace.sm + 4,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: HcColors.gold.withValues(
                                        alpha: 0.14,
                                      ),
                                    ),
                                    child: Icon(
                                      GamificationVisuals.iconForXpSource(
                                        tx.source,
                                      ),
                                      color: HcColors.gold,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: HcSpace.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tx.displayDescription,
                                          style: HcText.bodyStrong,
                                        ),
                                        Text(
                                          tx.source.label,
                                          style: HcText.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '+${tx.amount} XP',
                                    style: HcText.bodyStrong.copyWith(
                                      color: HcColors.goldLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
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

class _TierRow extends StatelessWidget {
  const _TierRow({
    required this.minLevel,
    required this.title,
    required this.xp,
    required this.reached,
  });

  final int minLevel;
  final String title;
  final int xp;
  final bool reached;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          reached ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 20,
          color: reached ? HcColors.gold : HcColors.sandMuted,
        ),
        const SizedBox(width: HcSpace.sm),
        Expanded(
          child: Text(
            'Lv $minLevel · $title',
            style: HcText.bodyStrong.copyWith(
              color: reached ? HcColors.ivory : HcColors.sandMuted,
            ),
          ),
        ),
        Text(
          '$xp XP',
          style: HcText.caption.copyWith(
            color: reached ? HcColors.goldLight : HcColors.sandMuted,
          ),
        ),
      ],
    );
  }
}
