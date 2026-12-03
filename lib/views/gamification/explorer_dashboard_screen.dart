import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
import '../home/testing_home_screen.dart';
import 'widgets/gamification_icons.dart';
import 'widgets/level_progress_card.dart';
import 'widgets/notification_bell_button.dart';

/// Page 1 (Member 5): Explorer Dashboard — central hub for XP, streaks,
/// daily challenges, achievements, badges, leaderboard, and notifications.
class ExplorerDashboardScreen extends StatelessWidget {
  const ExplorerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gamification = context.gamification;
    final leaderboard = context.leaderboard;
    final levelInfo = gamification.levelInfo;
    final streak = gamification.streakInfo;
    final myRank = leaderboard.currentUserEntry?.rank;

    var seq = 0;
    Widget enter(Widget child) => HcEntrance(index: seq++, child: child);

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: GamificationVisuals.maybeBackButton(context),
        title: const Text('Explorer Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Testing Hub',
            icon: const Icon(Icons.science_outlined, color: HcColors.goldLight),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.of(context).push(
                HcPageRoute<void>(builder: (_) => const TestingHomeScreen()),
              );
            },
          ),
          const NotificationBellButton(),
        ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CairoBackdrop(skylineHeight: .26)),
          SafeArea(
            child: RefreshIndicator(
              color: HcColors.gold,
              backgroundColor: HcColors.plum,
              onRefresh: () => GamificationScope.read(context).refreshAll(),
              child: ListView(
                padding: const EdgeInsets.all(HcSpace.lg),
                children: [
                  if (gamification.loadError != null) ...[
                    _ErrorBanner(
                      message: gamification.loadError!.message,
                      onRetry: () =>
                          GamificationScope.read(context).refreshAll(),
                    ),
                    const SizedBox(height: HcSpace.md),
                  ],

                  // Level & XP summary card
                  enter(
                    LevelProgressCard(
                      levelInfo: levelInfo,
                      pinnedBadge: gamification.pinnedBadge,
                      onTap: () => Navigator.of(context)
                          .pushNamed(AppRoutes.xpLevelProgress),
                    ),
                  ),
                  const SizedBox(height: HcSpace.md),

                  // Contextual Next-Step Action Banner (UX spotlight)
                  if (!streak.checkedInToday) ...[
                    enter(
                      _SpotlightBanner(
                        icon: Icons.local_fire_department_rounded,
                        title: streak.atRisk
                            ? 'Keep your ${streak.currentStreak}-day streak alive!'
                            : 'Start today’s Cairo exploration',
                        subtitle: 'Tap to record your daily check-in (+15 XP).',
                        ctaLabel: 'Check In',
                        busy: gamification.isMutating,
                        onAction: () async {
                          HapticFeedback.mediumImpact();
                          try {
                            await gamification.recordDailyCheckIn();
                            if (context.mounted) {
                              HcFeedback.success(
                                context,
                                'Daily check-in recorded! +15 XP',
                              );
                            }
                          } on AppException catch (e) {
                            if (context.mounted) {
                              HcFeedback.error(context, e.message);
                            }
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: HcSpace.md),
                  ] else if (gamification.claimableChallengesCount > 0) ...[
                    enter(
                      _SpotlightBanner(
                        icon: Icons.card_giftcard_rounded,
                        title:
                            '${gamification.claimableChallengesCount} Daily Reward${gamification.claimableChallengesCount == 1 ? '' : 's'} Ready!',
                        subtitle:
                            'Collect your completed mission XP before midnight.',
                        ctaLabel: 'Claim',
                        busy: false,
                        onAction: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(context)
                              .pushNamed(AppRoutes.monthlyChallenges);
                        },
                      ),
                    ),
                    const SizedBox(height: HcSpace.md),
                  ],

                  // Quick stat strip: Streak / Badges / Rank
                  enter(
                    Row(
                      children: [
                        Expanded(
                          child: _QuickStatTile(
                            icon: Icons.local_fire_department_rounded,
                            label: 'Streak',
                            value: '${streak.currentStreak}d',
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.streaks),
                          ),
                        ),
                        const SizedBox(width: HcSpace.sm),
                        Expanded(
                          child: _QuickStatTile(
                            icon: Icons.military_tech_outlined,
                            label: 'Badges',
                            value:
                                '${gamification.earnedBadgesCount}/${gamification.badges.length}',
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.badges),
                          ),
                        ),
                        const SizedBox(width: HcSpace.sm),
                        Expanded(
                          child: _QuickStatTile(
                            icon: Icons.leaderboard_outlined,
                            label: 'Rank',
                            value: myRank == null ? '—' : '#$myRank',
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.leaderboard),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const HcSectionLabel('Explore & Compete'),
                  enter(
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: HcSpace.sm,
                      mainAxisSpacing: HcSpace.sm,
                      childAspectRatio: 1.38,
                      children: [
                        _NavCard(
                          icon: Icons.trending_up_rounded,
                          title: 'XP & Levels',
                          subtitle: '${levelInfo.totalXp} XP',
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.xpLevelProgress),
                        ),
                        _NavCard(
                          icon: Icons.emoji_events_outlined,
                          title: 'Achievements',
                          subtitle:
                              '${gamification.unlockedAchievementsCount}/${gamification.achievements.length} unlocked',
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.achievements),
                        ),
                        _NavCard(
                          icon: Icons.military_tech_outlined,
                          title: 'Badges',
                          subtitle: '${gamification.earnedBadgesCount} earned',
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.badges),
                        ),
                        _NavCard(
                          icon: Icons.leaderboard_outlined,
                          title: 'Leaderboard',
                          subtitle: myRank == null
                              ? 'See rankings'
                              : 'Ranked #$myRank',
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.leaderboard),
                        ),
                        _NavCard(
                          icon: Icons.task_alt_rounded,
                          title: 'Monthly Challenges',
                          subtitle: gamification.claimableChallengesCount > 0
                              ? '${gamification.claimableChallengesCount} ready to claim!'
                              : '${gamification.monthlyChallenges.length} active today',
                          highlight: gamification.claimableChallengesCount > 0,
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.monthlyChallenges),
                        ),
                        _NavCard(
                          icon: Icons.local_fire_department_outlined,
                          title: 'Streaks',
                          subtitle: streak.checkedInToday
                              ? 'Checked in today'
                              : 'Check in now',
                          highlight: !streak.checkedInToday,
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.streaks),
                        ),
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

class _SpotlightBanner extends StatelessWidget {
  const _SpotlightBanner({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.busy,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final bool busy;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(HcSpace.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            HcColors.plumRaised,
            HcColors.plumAccent.withValues(alpha: 0.72),
          ],
        ),
        borderRadius: BorderRadius.circular(HcRadii.card),
        border: Border.all(color: HcColors.goldBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: HcColors.gold.withValues(alpha: 0.2),
            ),
            child: Icon(icon, color: HcColors.goldLight),
          ),
          const SizedBox(width: HcSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: HcText.bodyStrong),
                Text(subtitle, style: HcText.caption),
              ],
            ),
          ),
          const SizedBox(width: HcSpace.sm),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(HcRadii.button),
              onTap: busy ? null : onAction,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  gradient: busy ? null : HcColors.goldButton,
                  color: busy ? HcColors.plumRaised : null,
                  borderRadius: BorderRadius.circular(HcRadii.button),
                  border: Border.all(
                    color: HcColors.goldLight.withValues(alpha: 0.7),
                  ),
                ),
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: HcColors.gold,
                        ),
                      )
                    : Text(
                        ctaLabel,
                        style: HcText.label.copyWith(
                          color: HcColors.plumDeep,
                          fontWeight: FontWeight.w800,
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

class _QuickStatTile extends StatelessWidget {
  const _QuickStatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(HcRadii.card),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: HcCard(
          translucent: true,
          blur: false,
          padding: const EdgeInsets.symmetric(
            horizontal: HcSpace.sm,
            vertical: HcSpace.md,
          ),
          child: Column(
            children: [
              Icon(icon, color: HcColors.gold, size: 22),
              const SizedBox(height: 6),
              Text(value, style: HcText.headline),
              Text(label, style: HcText.caption),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavCard extends StatefulWidget {
  const _NavCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlight = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlight;

  @override
  State<_NavCard> createState() => _NavCardState();
}

class _NavCardState extends State<_NavCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduced = HcMotion.reduced(context);
    return AnimatedScale(
      scale: (!reduced && _pressed) ? 0.96 : 1.0,
      duration: HcMotion.fast,
      curve: HcMotion.enter,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(HcRadii.card),
          onHighlightChanged: (v) {
            if (_pressed != v) setState(() => _pressed = v);
          },
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          child: Container(
            padding: const EdgeInsets.all(HcSpace.md),
            decoration: BoxDecoration(
              color: HcColors.plum.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(HcRadii.card),
              border: Border.all(
                color: widget.highlight ? HcColors.gold : HcColors.goldHairline,
                width: widget.highlight ? 1.4 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(widget.icon, color: HcColors.goldLight),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: HcColors.sandMuted,
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title, style: HcText.bodyStrong),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HcText.caption.copyWith(
                        color:
                            widget.highlight ? HcColors.goldLight : HcColors.sand,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return HcCard(
      padding: const EdgeInsets.all(HcSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message,
            style: HcText.body.copyWith(color: HcColors.error),
          ),
          const SizedBox(height: HcSpace.sm),
          HcButton(
            label: 'Retry',
            variant: HcButtonVariant.outline,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
