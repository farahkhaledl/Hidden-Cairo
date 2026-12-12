import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/quest_scope.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/location.dart';
import '../../models/quests/quest.dart';
import 'widgets/quest_ambience.dart';
import 'widgets/quest_card.dart';

/// Status filter tabs on the Quest List.
enum QuestListFilter {
  all('All'),
  available('Available'),
  inProgress('In Progress'),
  completed('Completed');

  const QuestListFilter(this.label);
  final String label;

  bool matches(QuestStatus s) => switch (this) {
    QuestListFilter.all => true,
    QuestListFilter.available =>
      s == QuestStatus.available || s == QuestStatus.locked,
    QuestListFilter.inProgress => s == QuestStatus.inProgress,
    QuestListFilter.completed => s == QuestStatus.completed,
  };
}

/// Page 1 (Member 3): Quest List.
///
/// Shows every quest, or only one area's quests when opened from Member 2's
/// Location Details with a [Location] argument.
class QuestListScreen extends StatefulWidget {
  const QuestListScreen({super.key, this.location, this.embedded = false});

  /// Limits the list to quests at this landmark.
  final Location? location;

  /// True inside the bottom-tab shell (no back button).
  final bool embedded;

  @override
  State<QuestListScreen> createState() => _QuestListScreenState();
}

class _QuestListScreenState extends State<QuestListScreen> {
  QuestListFilter _filter = QuestListFilter.all;
  Location? _location;

  @override
  void initState() {
    super.initState();
    _location = widget.location;
  }

  void _open(Quest quest) {
    HapticFeedback.selectionClick();
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.questDetails, arguments: quest.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.quests;
    final scoped =
        _location == null ? c.quests : c.questsForLocation(_location!.id);
    final visible =
        scoped.where((q) => _filter.matches(c.statusFor(q))).toList();
    final active = c.activeQuest;
    final showActive =
        active != null &&
        _filter == QuestListFilter.all &&
        (_location == null || active.locationId == _location!.id);

    Widget content;
    if (!c.hasLoaded && c.isLoading) {
      content = const Center(
        child: CircularProgressIndicator(
          color: HcColors.gold,
          semanticsLabel: 'Loading quests',
        ),
      );
    } else {
      content = RefreshIndicator(
        color: HcColors.gold,
        backgroundColor: HcColors.plum,
        onRefresh: c.load,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            HcSpace.lg,
            HcSpace.sm,
            HcSpace.lg,
            HcSpace.xxl,
          ),
          // header + quests (or one empty-state row)
          itemCount: 1 + (visible.isEmpty ? 1 : visible.length),
          separatorBuilder: (_, __) => const SizedBox(height: HcSpace.md),
          itemBuilder: (context, i) {
            if (i == 0) {
              return _Header(
                filter: _filter,
                location: _location,
                completed: c.completedQuestCount,
                total: c.quests.length,
                error: c.loadError?.message,
                onRetry: c.load,
                onFilter: (f) => setState(() => _filter = f),
                onClearLocation: () => setState(() => _location = null),
                active: showActive ? active : null,
                activeProgress: showActive ? c.completionRatio(active) : 0,
                onOpenActive: showActive ? () => _open(active) : null,
              );
            }
            if (visible.isEmpty) {
              return _EmptyState(
                filter: _filter,
                location: _location,
                onShowAll:
                    () => setState(() {
                      _filter = QuestListFilter.all;
                      _location = null;
                    }),
              );
            }
            final quest = visible[i - 1];
            final status = c.statusFor(quest);
            final missing = c.missingPrerequisites(quest);
            return HcEntrance(
              index: i,
              child: QuestCard(
                quest: quest,
                status: status,
                progress: c.completionRatio(quest),
                highlighted: showActive && quest.id == active.id,
                lockedReason:
                    missing.isEmpty
                        ? null
                        : 'Complete “${missing.join('”, “')}” to unlock.',
                onTap: () => _open(quest),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading:
            !widget.embedded && Navigator.of(context).canPop()
                ? IconButton(
                  tooltip: 'Back',
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: HcColors.ivory,
                    size: 20,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                )
                : null,
        title: const Text('Quests'),
      ),
      body: QuestScaffoldBody(child: content),
    );
  }
}

/// Backdrop + safe area used by the list (which manages its own app bar).
class QuestScaffoldBody extends StatelessWidget {
  const QuestScaffoldBody({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned.fill(child: CairoBackdrop(skylineHeight: .22)),
      const Positioned.fill(child: QuestAmbience()),
      SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: child,
          ),
        ),
      ),
    ],
  );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.filter,
    required this.location,
    required this.completed,
    required this.total,
    required this.error,
    required this.onRetry,
    required this.onFilter,
    required this.onClearLocation,
    required this.active,
    required this.activeProgress,
    required this.onOpenActive,
  });

  final QuestListFilter filter;
  final Location? location;
  final int completed;
  final int total;
  final String? error;
  final Future<void> Function() onRetry;
  final ValueChanged<QuestListFilter> onFilter;
  final VoidCallback onClearLocation;
  final Quest? active;
  final double activeProgress;
  final VoidCallback? onOpenActive;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          location == null
              ? 'Hidden Cairo Quests'
              : 'Quests at ${location!.name}',
          style: HcText.title,
        ),
        const SizedBox(height: 4),
        Text(
          'Follow clues through seven historic quarters, answer the past, and '
          'capture what others walk past.',
          style: HcText.body,
        ),
        const SizedBox(height: HcSpace.sm),
        Text('$completed of $total quests completed', style: HcText.caption),
        if (location != null) ...[
          const SizedBox(height: HcSpace.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: InputChip(
              avatar: const Icon(
                Icons.place_rounded,
                size: 16,
                color: HcColors.goldLight,
              ),
              label: Text(location!.name),
              onDeleted: onClearLocation,
              deleteButtonTooltipMessage: 'Show all areas',
            ),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: HcSpace.md),
          HcInlineMessage(message: error!),
          const SizedBox(height: HcSpace.sm),
          HcButton(
            label: 'Try again',
            variant: HcButtonVariant.outline,
            onPressed: onRetry,
          ),
        ],
        const SizedBox(height: HcSpace.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in QuestListFilter.values) ...[
                ChoiceChip(
                  label: Text(f.label),
                  selected: f == filter,
                  onSelected: (_) => onFilter(f),
                  showCheckmark: false,
                  selectedColor: HcColors.gold.withValues(alpha: 0.85),
                  backgroundColor: HcColors.plum,
                  side: const BorderSide(color: HcColors.goldBorder),
                  labelStyle: HcText.label.copyWith(
                    color: f == filter ? HcColors.plumDeep : HcColors.goldLight,
                    fontWeight: FontWeight.w700,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(HcRadii.button),
                  ),
                ),
                const SizedBox(width: HcSpace.sm),
              ],
            ],
          ),
        ),
        if (active != null) ...[
          const HcSectionLabel('Continue your quest'),
          _ActiveQuestBanner(
            quest: active!,
            progress: activeProgress,
            onTap: onOpenActive!,
          ),
        ],
        const HcSectionLabel('All quests'),
      ],
    );
  }
}

class _ActiveQuestBanner extends StatelessWidget {
  const _ActiveQuestBanner({
    required this.quest,
    required this.progress,
    required this.onTap,
  });

  final Quest quest;
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(HcRadii.card),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(HcSpace.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(HcRadii.card),
            gradient: LinearGradient(
              colors: [HcColors.gold.withValues(alpha: 0.22), HcColors.plum],
            ),
            border: Border.all(color: HcColors.goldLight),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.hourglass_top_rounded,
                color: HcColors.goldLight,
                size: 30,
              ),
              const SizedBox(width: HcSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quest.title, style: HcText.bodyStrong),
                    Text(quest.locationName, style: HcText.caption),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: HcColors.plumRaised,
                        color: HcColors.gold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: HcSpace.sm),
              const Icon(
                Icons.arrow_forward_rounded,
                color: HcColors.goldLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.filter,
    required this.location,
    required this.onShowAll,
  });

  final QuestListFilter filter;
  final Location? location;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final message = switch (filter) {
      QuestListFilter.inProgress =>
        'No quests in progress. Start one to see it here.',
      QuestListFilter.completed =>
        'No completed quests yet. Your first one is waiting.',
      _ =>
        location == null
            ? 'No quests are available right now.'
            : 'No quests at ${location!.name} yet.',
    };
    return HcCard(
      translucent: true,
      blur: false,
      child: Column(
        children: [
          const Icon(
            Icons.travel_explore_rounded,
            size: 40,
            color: HcColors.gold,
          ),
          const SizedBox(height: HcSpace.sm),
          Text(message, style: HcText.body, textAlign: TextAlign.center),
          if (filter != QuestListFilter.all || location != null) ...[
            const SizedBox(height: HcSpace.md),
            HcButton(
              label: 'Show all quests',
              variant: HcButtonVariant.outline,
              onPressed: onShowAll,
            ),
          ],
        ],
      ),
    );
  }
}
