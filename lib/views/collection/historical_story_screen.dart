import 'package:flutter/material.dart';

import '../../controllers/collection_scope.dart';
import '../../controllers/gamification_scope.dart';
import '../../core/constants/cairo_history.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_button.dart';
import '../../models/gamification/gamification_event.dart';
import '../../models/location.dart';
import '../quests/widgets/quest_widgets.dart';
import 'widgets/collection_widgets.dart';

/// Page 1 (Member 4): Historical Story, the story of one landmark as
/// simple text.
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

  /// Asks Member 5 to give the story's XP once. If it fails, the story can
  /// still be read.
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
    final saved = c.isSaved(location.id);

    if (story == null) {
      return const QuestScaffold(
        title: 'Historical Story',
        body: Center(
          child: CollectionEmptyState(
            icon: Icons.menu_book_rounded,
            title: 'Story coming soon',
            message: 'This landmark has no written story yet.',
          ),
        ),
      );
    }

    return QuestScaffold(
      title: 'Historical Story',
      actions: [
        SaveHeartButton(location: location),
        const CollectionHomeButton(),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          HcSpace.lg,
          HcSpace.md,
          HcSpace.lg,
          HcSpace.xxl,
        ),
        children: [
          LandmarkImage(location: location, aspectRatio: 16 / 10),
          const SizedBox(height: HcSpace.lg),
          Text(location.name, style: HcText.title),
          const SizedBox(height: HcSpace.xs),
          Text(
            '${story.era} · ${story.period}',
            style: HcText.label.copyWith(color: HcColors.goldLight),
          ),
          const SizedBox(height: HcSpace.sm),
          Wrap(
            spacing: HcSpace.sm,
            runSpacing: HcSpace.sm,
            children: [
              DiscoveryChip(discovered: c.isDiscovered(location.id)),
              if (c.storyRewarded(location.id))
                const QuestChip(
                  label: 'Story unlocked',
                  icon: Icons.lock_open_rounded,
                  color: HcColors.success,
                  filled: true,
                ),
            ],
          ),
          const SizedBox(height: HcSpace.lg),
          // The story itself: plain text paragraphs.
          for (final paragraph in story.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: HcSpace.md),
              child: Text(paragraph, style: HcText.body.copyWith(height: 1.6)),
            ),
          const SizedBox(height: HcSpace.md),
          HcButton(
            label: 'Discovery Details',
            icon: Icons.verified_outlined,
            trailingArrow: true,
            onPressed: () => CollectionNav.discovery(context, location),
          ),
          const SizedBox(height: HcSpace.sm),
          HcButton(
            label: saved ? 'Remove from Saved' : 'Save Location',
            icon:
                saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            variant: HcButtonVariant.outline,
            onPressed: () => toggleSavedLocation(context, location),
          ),
        ],
      ),
    );
  }
}
