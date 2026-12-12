import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/gamification_scope.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/gamification/app_notification.dart';
import 'widgets/gamification_icons.dart';

/// Page 8 (Member 5): Notifications — chronological in-app feed for level-ups,
/// achievements, badges, streaks, and daily challenges.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  String? _routeForNotification(AppNotification n) => switch (n.type) {
    NotificationType.levelUp => AppRoutes.xpLevelProgress,
    NotificationType.achievementUnlocked => AppRoutes.achievements,
    NotificationType.badgeEarned => AppRoutes.badges,
    NotificationType.streakMilestone => AppRoutes.streaks,
    NotificationType.monthlyChallenge => AppRoutes.monthlyChallenges,
    NotificationType.system => null,
  };

  @override
  Widget build(BuildContext context) {
    final nc = context.notifications;
    final items = nc.notifications;

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: GamificationVisuals.maybeBackButton(context),
        title: const Text('Notifications'),
        actions: [
          if (nc.hasUnread)
            TextButton(
              onPressed: () async {
                HapticFeedback.selectionClick();
                await nc.markAllAsRead();
                if (context.mounted) {
                  HcFeedback.success(context, 'All notifications marked read.');
                }
              },
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CairoBackdrop(skylineHeight: .24)),
          SafeArea(
            child: RefreshIndicator(
              color: HcColors.gold,
              backgroundColor: HcColors.plum,
              onRefresh: nc.load,
              child:
                  items.isEmpty
                      ? ListView(
                        padding: const EdgeInsets.all(HcSpace.lg),
                        children: [
                          HcCard(
                            translucent: true,
                            blur: false,
                            padding: const EdgeInsets.all(HcSpace.xl),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.notifications_none_rounded,
                                  size: 44,
                                  color: HcColors.sandMuted,
                                ),
                                const SizedBox(height: HcSpace.sm),
                                Text('All caught up', style: HcText.headline),
                                const SizedBox(height: 4),
                                Text(
                                  'Level-ups, unlocked badges, streak milestones, and challenge rewards will appear here.',
                                  textAlign: TextAlign.center,
                                  style: HcText.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                      : ListView.separated(
                        padding: const EdgeInsets.all(HcSpace.lg),
                        itemCount: items.length,
                        separatorBuilder:
                            (_, __) => const SizedBox(height: HcSpace.sm),
                        itemBuilder: (context, index) {
                          final n = items[index];
                          return Dismissible(
                            key: ValueKey(n.id),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => nc.dismiss(n.id),
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: HcSpace.lg),
                              decoration: BoxDecoration(
                                color: HcColors.error.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(
                                  HcRadii.card,
                                ),
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: HcColors.error,
                              ),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  HcRadii.card,
                                ),
                                onTap: () async {
                                  HapticFeedback.selectionClick();
                                  await nc.markAsRead(n.id);
                                  final route = _routeForNotification(n);
                                  if (route != null && context.mounted) {
                                    Navigator.of(context).pushNamed(route);
                                  }
                                },
                                child: AnimatedContainer(
                                  duration: HcMotion.of(context, HcMotion.fast),
                                  padding: const EdgeInsets.all(HcSpace.md),
                                  decoration: BoxDecoration(
                                    color:
                                        n.isRead
                                            ? HcColors.plum.withValues(
                                              alpha: 0.65,
                                            )
                                            : HcColors.plumRaised.withValues(
                                              alpha: 0.92,
                                            ),
                                    borderRadius: BorderRadius.circular(
                                      HcRadii.card,
                                    ),
                                    border: Border.all(
                                      color:
                                          n.isRead
                                              ? HcColors.goldHairline
                                              : HcColors.gold,
                                      width: n.isRead ? 1 : 1.3,
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: HcColors.gold.withValues(
                                            alpha: 0.16,
                                          ),
                                        ),
                                        child: Icon(
                                          GamificationVisuals.iconForNotification(
                                            n.type,
                                          ),
                                          color: HcColors.goldLight,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: HcSpace.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    n.title,
                                                    style: HcText.bodyStrong,
                                                  ),
                                                ),
                                                if (!n.isRead)
                                                  Container(
                                                    width: 8,
                                                    height: 8,
                                                    decoration:
                                                        const BoxDecoration(
                                                          shape:
                                                              BoxShape.circle,
                                                          color: HcColors.gold,
                                                        ),
                                                  ),
                                              ],
                                            ),
                                            if (n.body.isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Text(
                                                n.body,
                                                style: HcText.caption,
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
                          );
                        },
                      ),
            ),
          ),
        ],
      ),
    );
  }
}
