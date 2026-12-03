import 'package:flutter/material.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../models/gamification/app_notification.dart';
import '../../../models/gamification/badge.dart';
import '../../../models/gamification/monthly_challenge.dart';
import '../../../models/gamification/xp_progress.dart';

/// Shared icon, color, and AppBar helpers for Member 5 models.
abstract final class GamificationVisuals {
  static IconData iconForKey(String key) => switch (key) {
        'compass' => Icons.explore_outlined,
        'key' => Icons.vpn_key_outlined,
        'camera' => Icons.photo_camera_outlined,
        'scroll' => Icons.auto_stories_outlined,
        'flame' => Icons.local_fire_department_outlined,
        'crown' => Icons.workspace_premium_outlined,
        'medal' => Icons.military_tech_outlined,
        _ => Icons.star_outline_rounded,
      };

  static Color colorForTier(BadgeTier tier) => switch (tier) {
        BadgeTier.bronze => HcColors.bronze,
        BadgeTier.silver => const Color(0xFFC4CED4),
        BadgeTier.gold => HcColors.gold,
        BadgeTier.royal => const Color(0xFFD59BF6),
      };

  static IconData iconForNotification(NotificationType type) => switch (type) {
        NotificationType.levelUp => Icons.arrow_circle_up_rounded,
        NotificationType.achievementUnlocked => Icons.emoji_events_outlined,
        NotificationType.badgeEarned => Icons.military_tech_outlined,
        NotificationType.streakMilestone => Icons.local_fire_department_rounded,
        NotificationType.monthlyChallenge => Icons.calendar_month_rounded,
        NotificationType.system => Icons.notifications_outlined,
      };

  static IconData iconForChallenge(MonthlyChallengeType type) => switch (type) {
        MonthlyChallengeType.discoverLandmarks => Icons.place_outlined,
        MonthlyChallengeType.completeQuests => Icons.psychology_outlined,
        MonthlyChallengeType.submitPhotos => Icons.photo_camera_outlined,
        MonthlyChallengeType.unlockStories => Icons.menu_book_outlined,
        MonthlyChallengeType.saveFavorites => Icons.favorite_border_rounded,
        MonthlyChallengeType.dailyCheckIn =>
          Icons.local_fire_department_outlined,
      };

  static IconData iconForXpSource(XpSource source) => switch (source) {
        XpSource.landmarkDiscovery => Icons.place_outlined,
        XpSource.questCompletion => Icons.vpn_key_outlined,
        XpSource.photoChallenge => Icons.photo_camera_outlined,
        XpSource.storyUnlock => Icons.auto_stories_outlined,
        XpSource.favoriteSaved => Icons.favorite_outline_rounded,
        XpSource.monthlyChallenge => Icons.calendar_month_rounded,
        XpSource.dailyCheckIn => Icons.local_fire_department_outlined,
        XpSource.achievementBonus => Icons.emoji_events_outlined,
        XpSource.streakBonus => Icons.bolt_rounded,
        XpSource.other => Icons.star_outline_rounded,
      };

  static Widget? maybeBackButton(BuildContext context) {
    if (!Navigator.of(context).canPop()) return null;
    return IconButton(
      tooltip: 'Back',
      icon: const Icon(
        Icons.arrow_back_ios_new_rounded,
        color: HcColors.ivory,
        size: 20,
      ),
      onPressed: () => Navigator.of(context).maybePop(),
    );
  }
}
