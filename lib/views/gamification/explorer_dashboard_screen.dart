import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/collection_scope.dart';
import '../../controllers/gamification_scope.dart';
import '../../controllers/quest_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/planned_visit.dart';
import '../../services/local_database.dart';
import '../planner/planned_visits_screen.dart';
import 'widgets/gamification_icons.dart';
import 'widgets/level_progress_card.dart';
import 'widgets/notification_bell_button.dart';

/// Page 1 (Member 5): Explorer Dashboard — central hub for XP, streaks,
/// monthly challenges, your quests and collection (Members 3 and 4), achievements, badges, leaderboard, and notifications.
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
                      onRetry:
                          () => GamificationScope.read(context).refreshAll(),
                    ),
                    const SizedBox(height: HcSpace.md),
                  ],

                  // Level & XP summary card
                  enter(
                    LevelProgressCard(
                      levelInfo: levelInfo,
                      pinnedBadge: gamification.pinnedBadge,
                      onTap:
                          () => Navigator.of(
                            context,
                          ).pushNamed(AppRoutes.xpLevelProgress),
                    ),
                  ),
                  const SizedBox(height: HcSpace.md),

                  // Contextual Next-Step Action Banner (UX spotlight)
                  if (!streak.checkedInToday) ...[
                    enter(
                      _SpotlightBanner(
                        icon: Icons.local_fire_department_rounded,
                        title:
                            streak.atRisk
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
                            '${gamification.claimableChallengesCount} Monthly Reward${gamification.claimableChallengesCount == 1 ? '' : 's'} Ready!',
                        subtitle:
                            'Collect the XP for your finished challenges.',
                        ctaLabel: 'Claim',
                        busy: false,
                        onAction: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(
                            context,
                          ).pushNamed(AppRoutes.monthlyChallenges);
                        },
                      ),
                    ),
                    const SizedBox(height: HcSpace.md),
                  ],

                  // Next step from Member 3: continue the active quest.
                  if (streak.checkedInToday &&
                      gamification.claimableChallengesCount == 0 &&
                      QuestScope.maybeOf(context)?.activeQuest != null) ...[
                    enter(
                      Builder(
                        builder: (context) {
                          final quests = QuestScope.of(context);
                          final quest = quests.activeQuest!;
                          return _SpotlightBanner(
                            icon: Icons.flag_rounded,
                            title: 'Continue “${quest.title}”',
                            subtitle:
                                '${quests.completedStepCount(quest.id)} of '
                                '${quest.steps.length} steps done at '
                                '${quest.locationName}.',
                            ctaLabel: 'Continue',
                            busy: false,
                            onAction: () => Navigator.of(context).pushNamed(
                              AppRoutes.questDetails,
                              arguments: quest.id,
                            ),
                          );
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
                            onTap:
                                () => Navigator.of(
                                  context,
                                ).pushNamed(AppRoutes.streaks),
                          ),
                        ),
                        const SizedBox(width: HcSpace.sm),
                        Expanded(
                          child: _QuickStatTile(
                            icon: Icons.military_tech_outlined,
                            label: 'Badges',
                            value:
                                '${gamification.earnedBadgesCount}/${gamification.badges.length}',
                            onTap:
                                () => Navigator.of(
                                  context,
                                ).pushNamed(AppRoutes.badges),
                          ),
                        ),
                        const SizedBox(width: HcSpace.sm),
                        Expanded(
                          child: _QuickStatTile(
                            icon: Icons.leaderboard_outlined,
                            label: 'Rank',
                            value: myRank == null ? '—' : '#$myRank',
                            onTap:
                                () => Navigator.of(
                                  context,
                                ).pushNamed(AppRoutes.leaderboard),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (CollectionScope.maybeOf(context) != null ||
                      QuestScope.maybeOf(context) != null) ...[
                    const HcSectionLabel('My Cairo Journey'),
                    enter(const _JourneyCard()),
                  ],

                  const HcSectionLabel('Explore & Compete'),
                  enter(
                    Column(
                      children: [
                        _NavRow(
                          icon: Icons.emoji_events_outlined,
                          title: 'Achievements',
                          subtitle:
                              '${gamification.unlockedAchievementsCount}/${gamification.achievements.length} unlocked',
                          onTap:
                              () => Navigator.of(
                                context,
                              ).pushNamed(AppRoutes.achievements),
                        ),
                        _NavRow(
                          icon: Icons.task_alt_rounded,
                          title: 'Monthly Challenges',
                          subtitle:
                              gamification.claimableChallengesCount > 0
                                  ? '${gamification.claimableChallengesCount} ready to claim!'
                                  : '${gamification.monthlyChallenges.length} this month',
                          highlight: gamification.claimableChallengesCount > 0,
                          onTap:
                              () => Navigator.of(
                                context,
                              ).pushNamed(AppRoutes.monthlyChallenges),
                        ),
                        const _PlannedVisitsRow(),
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

/// Live progress from Member 3 (quests) and Member 4 (collection).
class _JourneyCard extends StatelessWidget {
  const _JourneyCard();

  @override
  Widget build(BuildContext context) {
    final quests = QuestScope.maybeOf(context);
    final collection = CollectionScope.maybeOf(context);
    return HcCard(
      translucent: true,
      blur: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (collection != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${collection.discoveredCount} of '
                    '${collection.totalCount} landmarks discovered',
                    style: HcText.bodyStrong,
                  ),
                ),
                Text(
                  '${(collection.progress * 100).round()}%',
                  style: HcText.label.copyWith(color: HcColors.goldLight),
                ),
              ],
            ),
            const SizedBox(height: HcSpace.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: collection.progress,
                minHeight: 7,
                backgroundColor: HcColors.plumRaised,
                color: HcColors.gold,
              ),
            ),
            const SizedBox(height: HcSpace.md),
          ],
          Row(
            children: [
              if (quests != null)
                Expanded(
                  child: _QuickStatTile(
                    icon: Icons.flag_rounded,
                    label: 'Quests done',
                    value:
                        '${quests.completedQuestCount}/${quests.quests.length}',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.quests),
                  ),
                ),
              if (quests != null && collection != null)
                const SizedBox(width: HcSpace.sm),
              if (collection != null) ...[
                Expanded(
                  child: _QuickStatTile(
                    icon: Icons.menu_book_rounded,
                    label: 'Stories',
                    value:
                        '${collection.unlockedStoryCount}/${collection.totalCount}',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.collection),
                  ),
                ),
                const SizedBox(width: HcSpace.sm),
                Expanded(
                  child: _QuickStatTile(
                    icon: Icons.favorite_rounded,
                    label: 'Saved',
                    value: '${collection.savedCount}',
                    onTap: () => Navigator.of(context)
                        .pushNamed(AppRoutes.savedLocations),
                  ),
                ),
              ],
            ],
          ),
          if (collection != null) ...[
            const SizedBox(height: HcSpace.md),
            HcButton(
              label: 'Open My Cairo Collection',
              icon: Icons.collections_bookmark_outlined,
              variant: HcButtonVariant.outline,
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.collection),
            ),
          ],
        ],
      ),
    );
  }
}

/// Shows the next planned visit (SQLite) and opens the Planned Visits page.
class _PlannedVisitsRow extends StatefulWidget {
  const _PlannedVisitsRow();

  @override
  State<_PlannedVisitsRow> createState() => _PlannedVisitsRowState();
}

class _PlannedVisitsRowState extends State<_PlannedVisitsRow> {
  final LocalDatabase _db = LocalDatabase.instance;

  List<PlannedVisit> _visits = [];
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // The dashboard tab stays open in the background, so it listens for
    // visits that are added, moved or deleted on other pages.
    _db.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _db.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final visits = await _db.getVisits();
      if (!mounted) return;
      setState(() {
        _visits = visits;
        _failed = false;
      });
    } catch (e) {
      debugPrint('Dashboard: could not load planned visits: $e');
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  String get _subtitle {
    if (_failed) return 'Could not load your visits';
    if (_visits.isEmpty) return 'No visits planned yet';

    // Visits are sorted soonest first; skip the ones before today.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming =
        _visits.where((v) => !v.visitDate.isBefore(today)).toList();
    if (upcoming.isEmpty) return 'No upcoming visits';

    final next = upcoming.first;
    return 'Next: ${next.locationName}, ${HcDateFormat.long(next.visitDate)}';
  }

  @override
  Widget build(BuildContext context) {
    return _NavRow(
      icon: Icons.event_note_outlined,
      title:
          _visits.isEmpty
              ? 'Planned Visits'
              : 'Planned Visits (${_visits.length})',
      subtitle: _subtitle,
      onTap:
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PlannedVisitsScreen()),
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
                child:
                    busy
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

/// Full-width destination row: gold medallion, title, live detail, arrow.
/// Echoes the quest cards, with a warm gold glow when something is waiting.
class _NavRow extends StatefulWidget {
  const _NavRow({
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
  State<_NavRow> createState() => _NavRowState();
}

class _NavRowState extends State<_NavRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduced = HcMotion.reduced(context);
    final hot = widget.highlight;
    return Padding(
      padding: const EdgeInsets.only(bottom: HcSpace.sm),
      child: AnimatedScale(
        scale: (!reduced && _pressed) ? 0.98 : 1.0,
        duration: HcMotion.fast,
        curve: HcMotion.enter,
        child: Semantics(
          button: true,
          label: '${widget.title}, ${widget.subtitle}',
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
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: HcSpace.md,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(HcRadii.card),
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      hot
                          ? HcColors.gold.withValues(alpha: 0.22)
                          : HcColors.plumRaised.withValues(alpha: 0.9),
                      HcColors.plum.withValues(alpha: 0.92),
                    ],
                  ),
                  border: Border.all(
                    color: hot ? HcColors.goldLight : HcColors.goldHairline,
                    width: hot ? 1.4 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: HcColors.night.withValues(alpha: 0.55),
                        border: Border.all(
                          color: hot ? HcColors.goldLight : HcColors.goldBorder,
                          width: 1.4,
                        ),
                      ),
                      child: Icon(widget.icon, color: HcColors.goldLight),
                    ),
                    const SizedBox(width: HcSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title, style: HcText.bodyStrong),
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: HcText.caption.copyWith(
                              color: hot ? HcColors.goldLight : HcColors.sand,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: HcSpace.sm),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: hot ? HcColors.goldLight : HcColors.gold,
                    ),
                  ],
                ),
              ),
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
          Text(message, style: HcText.body.copyWith(color: HcColors.error)),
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
