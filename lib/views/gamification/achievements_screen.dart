import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/gamification_scope.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/gamification/achievement.dart';
import 'widgets/achievement_card.dart';
import 'widgets/gamification_icons.dart';

enum _AchievementFilter { all, unlocked, inProgress }

/// Page 3 (Member 5): Achievements — filterable catalog with live progress
/// tracking and XP reward badges.
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  _AchievementFilter _filter = _AchievementFilter.all;
  AchievementCategory? _category;

  @override
  Widget build(BuildContext context) {
    final g = context.gamification;
    final all = g.achievements;
    final unlockedCount = g.unlockedAchievementsCount;

    final filtered =
        all.where((item) {
          if (_filter == _AchievementFilter.unlocked && !item.isUnlocked) {
            return false;
          }
          if (_filter == _AchievementFilter.inProgress && item.isUnlocked) {
            return false;
          }
          if (_category != null && item.achievement.category != _category) {
            return false;
          }
          return true;
        }).toList();

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: GamificationVisuals.maybeBackButton(context),
        title: const Text('Achievements'),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CairoBackdrop(skylineHeight: .24)),
          SafeArea(
            child: RefreshIndicator(
              color: HcColors.gold,
              backgroundColor: HcColors.plum,
              onRefresh: g.load,
              child: ListView(
                padding: const EdgeInsets.all(HcSpace.lg),
                children: [
                  HcCard(
                    translucent: true,
                    blur: false,
                    padding: const EdgeInsets.all(HcSpace.md),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.emoji_events_outlined,
                          color: HcColors.gold,
                          size: 32,
                        ),
                        const SizedBox(width: HcSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$unlockedCount of ${all.length} Unlocked',
                                style: HcText.headline,
                              ),
                              Text(
                                'Complete milestones across Cairo to earn bonus XP and badges.',
                                style: HcText.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: HcSpace.md),

                  // Status filter bar
                  Row(
                    children: [
                      _FilterPill(
                        label: 'All',
                        selected: _filter == _AchievementFilter.all,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _filter = _AchievementFilter.all);
                        },
                      ),
                      const SizedBox(width: HcSpace.sm),
                      _FilterPill(
                        label: 'Unlocked',
                        selected: _filter == _AchievementFilter.unlocked,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _filter = _AchievementFilter.unlocked);
                        },
                      ),
                      const SizedBox(width: HcSpace.sm),
                      _FilterPill(
                        label: 'In Progress',
                        selected: _filter == _AchievementFilter.inProgress,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _filter = _AchievementFilter.inProgress,
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: HcSpace.sm),

                  // Category filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _CategoryChip(
                          label: 'All Categories',
                          selected: _category == null,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _category = null);
                          },
                        ),
                        for (final c in AchievementCategory.values) ...[
                          const SizedBox(width: HcSpace.xs + 2),
                          _CategoryChip(
                            label: c.label,
                            selected: _category == c,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _category = c);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: HcSpace.md),

                  AnimatedSwitcher(
                    duration: HcMotion.of(context, HcMotion.fast),
                    switchInCurve: HcMotion.enter,
                    child:
                        filtered.isEmpty
                            ? HcCard(
                              key: const ValueKey('empty'),
                              translucent: true,
                              blur: false,
                              padding: const EdgeInsets.all(HcSpace.lg),
                              child: Text(
                                'No achievements match this filter yet.',
                                textAlign: TextAlign.center,
                                style: HcText.body,
                              ),
                            )
                            : Column(
                              key: ValueKey(
                                '${_filter.name}:${_category?.name}',
                              ),
                              children: [
                                for (final item in filtered) ...[
                                  AchievementCard(item: item),
                                  const SizedBox(height: HcSpace.sm),
                                ],
                              ],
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

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color:
                  selected
                      ? HcColors.gold
                      : HcColors.plum.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? HcColors.goldLight : HcColors.goldHairline,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: HcText.label.copyWith(
                color: selected ? HcColors.plumDeep : HcColors.sand,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color:
                selected
                    ? HcColors.plumAccent
                    : HcColors.plumDeep.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? HcColors.gold : HcColors.goldHairline,
            ),
          ),
          child: Text(
            label,
            style: HcText.caption.copyWith(
              color: selected ? HcColors.ivory : HcColors.sand,
            ),
          ),
        ),
      ),
    );
  }
}
