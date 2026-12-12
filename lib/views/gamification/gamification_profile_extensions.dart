import 'package:flutter/material.dart';

import '../../controllers/gamification_scope.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../profile/profile_extensions.dart';
import 'widgets/level_progress_card.dart';

/// Plugs Member 5's Level/XP bar and Gamification stats into Member 1's
/// `ProfileScreen` without editing a single line of Member 1's UI code.
void registerGamificationProfileExtensions() {
  ProfileExtensions.register(
    ProfileSlot.header,
    id: 'gamification.level',
    order: 10,
    builder: (context, profile) {
      final scope = GamificationScope.maybeOf(
        context,
        aspect: GamificationAspect.gamification,
      );
      if (scope == null) return const SizedBox.shrink();
      final g = scope.gamification;
      return LevelProgressCard(
        levelInfo: g.levelInfo,
        pinnedBadge: g.pinnedBadge,
        compact: true,
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.xpLevelProgress),
      );
    },
  );

  ProfileExtensions.register(
    ProfileSlot.stats,
    id: 'gamification.stats',
    order: 10,
    builder: (context, profile) {
      final scope = GamificationScope.maybeOf(
        context,
        aspect: GamificationAspect.gamification,
      );
      if (scope == null) return const SizedBox.shrink();
      final g = scope.gamification;
      return Row(
        children: [
          Expanded(
            child: _ProfileStatBox(
              label: 'Total XP',
              value: '${g.summary?.totalXp ?? 0}',
              onTap:
                  () => Navigator.of(
                    context,
                  ).pushNamed(AppRoutes.xpLevelProgress),
            ),
          ),
          const SizedBox(width: HcSpace.sm),
          Expanded(
            child: _ProfileStatBox(
              label: 'Badges',
              value: '${g.earnedBadgesCount}',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.badges),
            ),
          ),
          const SizedBox(width: HcSpace.sm),
          Expanded(
            child: _ProfileStatBox(
              label: 'Streak',
              value: '${g.streakInfo.currentStreak}d',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.streaks),
            ),
          ),
        ],
      );
    },
  );
}

class _ProfileStatBox extends StatelessWidget {
  const _ProfileStatBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(HcRadii.card),
        onTap: onTap,
        child: HcCard(
          translucent: true,
          blur: false,
          padding: const EdgeInsets.symmetric(
            horizontal: HcSpace.sm,
            vertical: HcSpace.md,
          ),
          child: Column(
            children: [
              Text(
                value,
                style: HcText.headline.copyWith(color: HcColors.goldLight),
              ),
              const SizedBox(height: 2),
              Text(label, style: HcText.caption),
            ],
          ),
        ),
      ),
    );
  }
}
