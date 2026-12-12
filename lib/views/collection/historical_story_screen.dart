import 'package:flutter/material.dart';

import '../../controllers/collection_scope.dart';
import '../../controllers/gamification_scope.dart';
import '../../core/constants/cairo_history.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/collection/landmark_story.dart';
import '../../models/gamification/gamification_event.dart';
import '../../models/location.dart';
import '../quests/widgets/quest_widgets.dart';
import 'widgets/collection_widgets.dart';

/// Page 1 (Member 4): Historical Story, an immersive read for one landmark.
///
/// Opened from Location Details (Member 2), quests (Member 3) and the
/// collection. The first time a story is read, Member 5's
/// `storyUnlocked` event pays its XP (once; the server ignores repeats).
class HistoricalStoryScreen extends StatefulWidget {
  const HistoricalStoryScreen({super.key, required this.location});

  final Location location;

  @override
  State<HistoricalStoryScreen> createState() => _HistoricalStoryScreenState();
}

class _HistoricalStoryScreenState extends State<HistoricalStoryScreen> {
  bool _rewardRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _unlockStory();
  }

  /// Emits Member 5's story event once the explorer's XP data is loaded and
  /// shows that this story hasn't paid yet. Failures are silent: reading
  /// must never depend on the reward.
  void _unlockStory() {
    if (_rewardRequested) return;
    final g = GamificationScope.maybeOf(context)?.gamification;
    final collection = CollectionScope.maybeOf(context);
    if (g == null || collection == null || g.summary == null) return;
    _rewardRequested = true;
    if (collection.storyRewarded(widget.location.id)) return;
    g
        .trackEvent(
          GamificationEvent.storyUnlocked(
            storyId: widget.location.id,
            storyTitle: widget.location.name,
          ),
        )
        .catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    final story = CairoHistory.byLocationId(location.id);
    final c = context.collection;
    final discovered = c.isDiscovered(location.id);
    var i = 0;
    Widget enter(Widget child) => HcEntrance(index: i++, child: child);

    return QuestScaffold(
      title: 'Historical Story',
      actions: [SaveHeartButton(location: location), const CollectionHomeButton()],
      body:
          story == null
              ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(HcSpace.lg),
                  child: CollectionEmptyState(
                    icon: Icons.menu_book_rounded,
                    title: 'Story coming soon',
                    message: 'This landmark has no written story yet.',
                  ),
                ),
              )
              : ListView(
                padding: const EdgeInsets.fromLTRB(
                  HcSpace.lg,
                  HcSpace.md,
                  HcSpace.lg,
                  HcSpace.xxl,
                ),
                children: [
                  enter(
                    _Hero(
                      location: location,
                      story: story,
                      discovered: discovered,
                    ),
                  ),
                  const SizedBox(height: HcSpace.lg),
                  enter(
                    Wrap(
                    spacing: HcSpace.sm,
                    runSpacing: HcSpace.sm,
                    children: [
                      DiscoveryChip(discovered: discovered),
                      QuestChip(
                        label: story.era,
                        icon: Icons.hourglass_bottom_rounded,
                        color: HcColors.goldLight,
                      ),
                      if (c.storyRewarded(location.id))
                        const QuestChip(
                          label: 'Story unlocked',
                          icon: Icons.lock_open_rounded,
                          color: HcColors.success,
                          filled: true,
                        ),
                    ],
                  ),
                  ),
                  const SizedBox(height: HcSpace.md),
                  enter(
                    Container(
                      padding: const EdgeInsets.only(left: HcSpace.md),
                      decoration: const BoxDecoration(
                        border: Border(
                          left: BorderSide(color: HcColors.gold, width: 2),
                        ),
                      ),
                      child: Text(
                        story.intro,
                        style: HcText.headline.copyWith(
                          fontSize: 19,
                          fontWeight: FontWeight.w500,
                          color: HcColors.ivory,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: HcSpace.lg),
                  enter(const HcOrnamentDivider(label: 'THE STORY')),
                  const SizedBox(height: HcSpace.md),
                  for (var s = 0; s < story.sections.length; s++)
                    enter(_Chapter(number: s + 1, section: story.sections[s])),
                  const HcSectionLabel('Why it matters'),
                  enter(
                    HcCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SIGNIFICANCE', style: HcText.eyebrow),
                          const SizedBox(height: HcSpace.sm),
                          Text(story.significance, style: HcText.body),
                        ],
                      ),
                    ),
                  ),
                  const HcSectionLabel('Historical highlights'),
                  enter(_Highlights(items: story.highlights)),
                  const SizedBox(height: HcSpace.lg),
                  enter(
                    HcButton(
                      label: 'Discovery Details',
                      icon: Icons.verified_outlined,
                      trailingArrow: true,
                      onPressed:
                          () => CollectionNav.discovery(context, location),
                    ),
                  ),
                  const SizedBox(height: HcSpace.sm),
                  enter(
                    HcButton(
                      label:
                          c.isSaved(location.id)
                              ? 'Remove from Saved'
                              : 'Save Location',
                      icon:
                          c.isSaved(location.id)
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                      variant: HcButtonVariant.outline,
                      onPressed: () => toggleSavedLocation(context, location),
                    ),
                  ),
                  const SizedBox(height: HcSpace.sm),
                  enter(
                    HcButton(
                      label: 'Go Back',
                      icon: Icons.arrow_back_rounded,
                      variant: HcButtonVariant.outline,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  const SizedBox(height: HcSpace.sm),
                  enter(
                    HcButton(
                      label: 'Back to Home',
                      icon: Icons.home_rounded,
                      variant: HcButtonVariant.outline,
                      onPressed: () =>
                          Navigator.of(context).popUntil((r) => r.isFirst),
                    ),
                  ),
                ],
              ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.location,
    required this.story,
    required this.discovered,
  });

  final Location location;
  final LandmarkStory story;
  final bool discovered;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      LandmarkImage(location: location, aspectRatio: 4 / 3.4),
      Positioned(
        left: HcSpace.md,
        right: HcSpace.md,
        bottom: HcSpace.md,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(story.period.toUpperCase(), style: HcText.eyebrow),
            const SizedBox(height: 4),
            Text(location.name, style: HcText.title),
          ],
        ),
      ),
    ],
  );
}

class _Chapter extends StatelessWidget {
  const _Chapter({required this.number, required this.section});
  final int number;
  final StorySection section;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: HcSpace.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: HcColors.gold.withValues(alpha: 0.18),
                border: Border.all(color: HcColors.goldBorder),
              ),
              child: Text(
                '$number',
                style: HcText.label.copyWith(color: HcColors.goldLight),
              ),
            ),
            const SizedBox(width: HcSpace.sm),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(section.title, style: HcText.headline),
              ),
            ),
          ],
        ),
        const SizedBox(height: HcSpace.sm),
        Text(section.body, style: HcText.body.copyWith(height: 1.6)),
      ],
    ),
  );
}

class _Highlights extends StatelessWidget {
  const _Highlights({required this.items});
  final List<String> items;

  @override
  Widget build(BuildContext context) => HcCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var idx = 0; idx < items.length; idx++) ...[
          if (idx > 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: HcSpace.sm),
              child: Divider(),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: HcColors.gold,
                ),
              ),
              const SizedBox(width: HcSpace.sm),
              Expanded(child: Text(items[idx], style: HcText.body)),
            ],
          ),
        ],
      ],
    ),
  );
}
