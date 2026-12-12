import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/auth_scope.dart';
import '../../controllers/gamification_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/winged_avatar.dart';
import '../../models/gamification/app_notification.dart';
import '../../models/gamification/gamification_event.dart';
import '../../repositories/sandbox_gamification_store.dart';
import '../gamification/widgets/gamification_icons.dart';

/// Descriptor for a button on [TestingHomeScreen].
class TestPageItem {
  const TestPageItem({
    required this.title,
    this.subtitle,
    this.icon = Icons.science_outlined,
    this.routeName,
    this.builder,
  }) : assert(
         routeName != null || builder != null,
         'Provide either routeName or builder.',
       );

  final String title;
  final String? subtitle;
  final IconData icon;
  final String? routeName;
  final WidgetBuilder? builder;
}

/// TEMPORARY manual-testing hub shown after login until Member 2 builds the
/// production Home/app shell.
///
/// Gives direct 1-tap access to every Member 5 page, plus an Interactive Event
/// Simulator and a Live Supabase vs. Local Sandbox switch for manual QA.
class TestingHomeScreen extends StatefulWidget {
  const TestingHomeScreen({super.key});

  /// Direct launch buttons for all 8 Member 5 pages (add more pages here anytime).
  static const List<TestPageItem> _testPages = <TestPageItem>[
    TestPageItem(
      title: 'Explorer Dashboard',
      subtitle: 'Member 5 hub — XP, streak, badges & rank',
      icon: Icons.dashboard_outlined,
      routeName: AppRoutes.explorerDashboard,
    ),
    TestPageItem(
      title: 'XP & Level Progress',
      subtitle: 'Level curve, rank titles & XP history',
      icon: Icons.trending_up_rounded,
      routeName: AppRoutes.xpLevelProgress,
    ),
    TestPageItem(
      title: 'Achievements',
      subtitle: 'Milestone progress, categories & XP rewards',
      icon: Icons.emoji_events_outlined,
      routeName: AppRoutes.achievements,
    ),
    TestPageItem(
      title: 'Badges',
      subtitle: 'Earned/locked tiers & pin to profile',
      icon: Icons.military_tech_outlined,
      routeName: AppRoutes.badges,
    ),
    TestPageItem(
      title: 'Leaderboard',
      subtitle: 'Weekly & All-Time rankings + podium',
      icon: Icons.leaderboard_outlined,
      routeName: AppRoutes.leaderboard,
    ),
    TestPageItem(
      title: 'Monthly Challenges',
      subtitle: 'Today’s missions & 1-tap XP claim',
      icon: Icons.task_alt_rounded,
      routeName: AppRoutes.monthlyChallenges,
    ),
    TestPageItem(
      title: 'Streaks',
      subtitle: '7-day calendar, check-in & milestones',
      icon: Icons.local_fire_department_outlined,
      routeName: AppRoutes.streaks,
    ),
    TestPageItem(
      title: 'Notifications',
      subtitle: 'Unread badge, mark read & swipe dismiss',
      icon: Icons.notifications_outlined,
      routeName: AppRoutes.notifications,
    ),
  ];

  @override
  State<TestingHomeScreen> createState() => _TestingHomeScreenState();
}

class _TestingHomeScreenState extends State<TestingHomeScreen> {
  int _simCounter = 0;

  void _openItem(BuildContext context, TestPageItem item) {
    HapticFeedback.selectionClick();
    if (item.routeName != null) {
      Navigator.of(context).pushNamed(item.routeName!);
    } else if (item.builder != null) {
      Navigator.of(context).push(HcPageRoute<void>(builder: item.builder!));
    }
  }

  Future<void> _runSimulatedAction(
    String successMessage,
    Future<void> Function() action,
  ) async {
    HapticFeedback.lightImpact();
    try {
      await action();
      if (mounted) {
        HcFeedback.success(context, successMessage);
      }
    } on AppException catch (e) {
      if (mounted) {
        HcFeedback.error(context, e.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.currentProfile;
    final scope = GamificationScope.maybeOf(context);
    final g = scope?.gamification;
    final holder = scope?.dataModeHolder;
    final unread = context.unreadNotificationCount;

    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar:
          canPop
              ? AppBar(
                leading: GamificationVisuals.maybeBackButton(context),
                title: const Text('Testing Hub'),
              )
              : null,
      body: Stack(
        children: [
          const Positioned.fill(child: CairoBackdrop(skylineHeight: .26)),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(HcSpace.lg),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: HcSpace.sm),
                      Center(
                        child: WingedAvatar(
                          imageUrl: p?.avatarUrl,
                          initials: p?.initials,
                          size: 76,
                        ),
                      ),
                      const SizedBox(height: HcSpace.sm + 4),
                      Text(
                        'Welcome, ${p?.displayName ?? 'explorer'}',
                        textAlign: TextAlign.center,
                        style: HcText.title,
                      ),
                      const SizedBox(height: HcSpace.xs),
                      Text(
                        g == null
                            ? 'Testing Home — launch screens below.'
                            : 'Lv ${g.levelInfo.level} · ${g.levelInfo.totalXp} XP · ${g.streakInfo.currentStreak}d Streak · $unread unread',
                        textAlign: TextAlign.center,
                        style: HcText.caption.copyWith(
                          color: HcColors.goldLight,
                        ),
                      ),
                      const SizedBox(height: HcSpace.md),

                      // ---- Data Mode Switch (Live Supabase vs Local Sandbox) ----
                      if (scope != null && holder != null) ...[
                        HcCard(
                          translucent: true,
                          blur: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: HcSpace.md,
                            vertical: HcSpace.sm,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    holder.isSandbox
                                        ? Icons.science_rounded
                                        : Icons.cloud_done_outlined,
                                    color: HcColors.gold,
                                  ),
                                  const SizedBox(width: HcSpace.sm + 2),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          holder.isSandbox
                                              ? 'Local Sandbox Mode'
                                              : 'Live Supabase Mode',
                                          style: HcText.bodyStrong,
                                        ),
                                        Text(
                                          holder.isSandbox
                                              ? 'Seeded local data for instant manual testing'
                                              : 'Connected to your Supabase project',
                                          style: HcText.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch(
                                    value: holder.isSandbox,
                                    onChanged: (useSandbox) async {
                                      await scope.setDataMode(
                                        useSandbox
                                            ? GamificationDataMode.sandbox
                                            : GamificationDataMode.live,
                                      );
                                      if (mounted) setState(() {});
                                    },
                                  ),
                                ],
                              ),
                              if (holder.isSandbox) ...[
                                const SizedBox(height: HcSpace.xs),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: () async {
                                      final messenger = ScaffoldMessenger.of(
                                        context,
                                      );
                                      await scope.resetSandbox();
                                      if (mounted) {
                                        setState(() {});
                                        messenger.showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Sandbox data reset!',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.restart_alt_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Reset Sandbox'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: HcSpace.sm),
                      ],

                      // ---- All 8 Member 5 pages ----
                      const HcSectionLabel('Member 5 — Gamification & Social'),
                      for (final item in TestingHomeScreen._testPages) ...[
                        _TestPageButton(
                          item: item,
                          badgeCount:
                              item.routeName == AppRoutes.notifications
                                  ? unread
                                  : 0,
                          onPressed: () => _openItem(context, item),
                        ),
                        const SizedBox(height: HcSpace.sm),
                      ],

                      // ---- Manual Event Simulator ----
                      if (scope != null && g != null) ...[
                        const HcSectionLabel('Manual Test Simulator'),
                        HcCard(
                          translucent: true,
                          blur: false,
                          padding: const EdgeInsets.all(HcSpace.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Trigger events from Members 2–4 to manually test XP, level-ups, achievements, badges, challenges, streaks & notifications:',
                                style: HcText.caption,
                              ),
                              const SizedBox(height: HcSpace.md),
                              Wrap(
                                spacing: HcSpace.sm,
                                runSpacing: HcSpace.sm,
                                children: [
                                  _SimChip(
                                    label: '+50 XP Landmark',
                                    icon: Icons.place_outlined,
                                    onTap:
                                        () => _runSimulatedAction(
                                          'Simulated landmark discovery (+50 XP)',
                                          () => g.trackEvent(
                                            GamificationEvent.landmarkDiscovered(
                                              landmarkId:
                                                  'sim-lm-${++_simCounter}',
                                              landmarkName:
                                                  'Al-Muizz Gate #$_simCounter',
                                            ),
                                          ),
                                        ),
                                  ),
                                  _SimChip(
                                    label: '+150 XP Quest',
                                    icon: Icons.vpn_key_outlined,
                                    onTap:
                                        () => _runSimulatedAction(
                                          'Simulated quest completion (+150 XP)',
                                          () => g.trackEvent(
                                            GamificationEvent.questCompleted(
                                              questId: 'sim-q-${++_simCounter}',
                                              questTitle:
                                                  'Citadel Mystery #$_simCounter',
                                            ),
                                          ),
                                        ),
                                  ),
                                  _SimChip(
                                    label: '+75 XP Photo',
                                    icon: Icons.photo_camera_outlined,
                                    onTap:
                                        () => _runSimulatedAction(
                                          'Simulated photo challenge (+75 XP)',
                                          () => g.trackEvent(
                                            GamificationEvent.photoChallengeSubmitted(
                                              challengeId:
                                                  'sim-photo-${++_simCounter}',
                                              title:
                                                  'Bab Zuweila Shot #$_simCounter',
                                            ),
                                          ),
                                        ),
                                  ),
                                  _SimChip(
                                    label: '+40 XP Story',
                                    icon: Icons.auto_stories_outlined,
                                    onTap:
                                        () => _runSimulatedAction(
                                          'Simulated story unlock (+40 XP)',
                                          () => g.trackEvent(
                                            GamificationEvent.storyUnlocked(
                                              storyId:
                                                  'sim-story-${++_simCounter}',
                                              storyTitle:
                                                  'Tale of Cairo #$_simCounter',
                                            ),
                                          ),
                                        ),
                                  ),
                                  _SimChip(
                                    label: 'Daily Check-In',
                                    icon: Icons.local_fire_department_outlined,
                                    onTap:
                                        () => _runSimulatedAction(
                                          'Daily check-in recorded!',
                                          g.recordDailyCheckIn,
                                        ),
                                  ),
                                  _SimChip(
                                    label: 'Test Notification',
                                    icon: Icons.notifications_active_outlined,
                                    onTap:
                                        () => _runSimulatedAction(
                                          'Test notification pushed!',
                                          () => scope.notifications.pushNotification(
                                            type: NotificationType.system,
                                            title:
                                                'Cairo Explorer Alert #${++_simCounter}',
                                            body:
                                                'Tap to verify mark-as-read or swipe to dismiss.',
                                          ),
                                        ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: HcSpace.md),
                      const HcOrnamentDivider(label: 'Account'),
                      const SizedBox(height: HcSpace.md),

                      HcButton(
                        label: 'My Profile',
                        icon: Icons.person_outline,
                        trailingArrow: true,
                        onPressed:
                            () => Navigator.of(
                              context,
                            ).pushNamed(AppRoutes.profile),
                      ),
                      const SizedBox(height: HcSpace.sm),
                      Row(
                        children: [
                          Expanded(
                            child: HcButton(
                              label: 'Edit Profile',
                              variant: HcButtonVariant.outline,
                              onPressed:
                                  () => Navigator.of(
                                    context,
                                  ).pushNamed(AppRoutes.editProfile),
                            ),
                          ),
                          const SizedBox(width: HcSpace.sm),
                          Expanded(
                            child: HcButton(
                              label: 'Settings',
                              variant: HcButtonVariant.outline,
                              onPressed:
                                  () => Navigator.of(
                                    context,
                                  ).pushNamed(AppRoutes.settings),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: HcSpace.lg),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TestPageButton extends StatelessWidget {
  const _TestPageButton({
    required this.item,
    required this.onPressed,
    this.badgeCount = 0,
  });

  final TestPageItem item;
  final VoidCallback onPressed;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(HcRadii.card),
        onTap: onPressed,
        child: HcCard(
          translucent: true,
          blur: false,
          padding: const EdgeInsets.symmetric(
            horizontal: HcSpace.md,
            vertical: HcSpace.sm + 4,
          ),
          child: Row(
            children: [
              Icon(item.icon, color: HcColors.gold),
              const SizedBox(width: HcSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: HcText.bodyStrong),
                    if (item.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(item.subtitle!, style: HcText.caption),
                    ],
                  ],
                ),
              ),
              if (badgeCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: HcColors.gold,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      color: HcColors.plumDeep,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: HcSpace.sm),
              ],
              const Icon(Icons.arrow_forward_rounded, color: HcColors.gold),
            ],
          ),
        ),
      ),
    );
  }
}

class _SimChip extends StatelessWidget {
  const _SimChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: HcColors.plumRaised,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: HcColors.goldBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: HcColors.goldLight),
              const SizedBox(width: 6),
              Text(
                label,
                style: HcText.caption.copyWith(color: HcColors.ivory),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
