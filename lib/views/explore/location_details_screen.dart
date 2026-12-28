import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/favorites_controller.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/location.dart';
import '../../models/planned_visit.dart';
import '../../services/local_database.dart';
import '../planner/planned_visits_screen.dart';
import 'widgets/ai_guide_sheet.dart';
import '../../core/routing/app_routes.dart';
import '../profile/widgets/profile_backdrop.dart';
import '../gamification/widgets/landmark_challenge_card.dart';
import '../../controllers/gamification_scope.dart';

/// Displays detailed information, historical facts, address, and favorite
/// state for any selected [Location].
class LocationDetailsScreen extends StatelessWidget {
  const LocationDetailsScreen({super.key, required this.location});

  final Location location;

  static const String _questRouteName = '/quests';

  @override
  Widget build(BuildContext context) {
    final favorites = FavoritesController.instance;
    final hasQuestPage = AppRouter.isRegistered(_questRouteName);
    final hasStoryPage = AppRouter.isRegistered(AppRoutes.historicalStory);
    var i = 0;
    Widget enter(Widget child) => HcEntrance(index: i++, child: child);

    return ListenableBuilder(
      listenable: favorites,
      builder: (context, _) {
        final isFav = favorites.isFavorite(location.id);

        void toggleFavorite() {
          HapticFeedback.selectionClick();
          final added = favorites.toggle(location.id);
          if (added) {
            final scope = GamificationScope.maybeOf(context);
            scope?.gamification.recordLandmarkFavorited(location);
          }
          HcFeedback.show(
            context,
            added
                ? '${location.name} added to favorites.'
                : '${location.name} removed from favorites.',
            kind: added ? HcFeedbackKind.success : HcFeedbackKind.info,
          );
        }

        return Scaffold(
          backgroundColor: HcColors.night,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Back',
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: HcColors.ivory,
                size: 20,
              ),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: Text(location.name, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: isFav ? 'Remove from favorites' : 'Add to favorites',
                icon: Icon(
                  isFav
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFav ? HcColors.goldLight : HcColors.gold,
                ),
                onPressed: toggleFavorite,
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: ProfileBackdrop(
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  HcSpace.lg,
                  HcSpace.md,
                  HcSpace.lg,
                  HcSpace.xxl,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          enter(_HeroImage(location: location)),
                          const SizedBox(height: HcSpace.lg),
                          enter(
                            Row(
                              children: [
                                Flexible(
                                  child: _CategoryBadge(
                                    label: location.category.label,
                                  ),
                                ),
                                const Spacer(),
                                _FavoriteButton(
                                  isFavorite: isFav,
                                  onTap: toggleFavorite,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: HcSpace.sm),
                          enter(Text(location.name, style: HcText.title)),
                          const SizedBox(height: HcSpace.xs),
                          enter(
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(
                                    Icons.place_outlined,
                                    size: 17,
                                    color: HcColors.gold,
                                  ),
                                ),
                                const SizedBox(width: HcSpace.xs),
                                Expanded(
                                  child: Text(
                                    location.address,
                                    style: HcText.label.copyWith(
                                      color: HcColors.sand,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: HcSpace.lg),
                          enter(const HcOrnamentDivider()),
                          const SizedBox(height: HcSpace.md),
                          enter(
                            HcCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('OVERVIEW', style: HcText.eyebrow),
                                  const SizedBox(height: HcSpace.sm),
                                  Text(
                                    location.description,
                                    style: HcText.body,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const HcSectionLabel('Historical Facts'),
                          enter(
                            HcCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (
                                    var idx = 0;
                                    idx < location.historicalFacts.length;
                                    idx++
                                  ) ...[
                                    if (idx > 0)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: HcSpace.sm,
                                        ),
                                        child: Divider(),
                                      ),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          margin: const EdgeInsets.only(top: 7),
                                          width: 6,
                                          height: 6,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: HcColors.gold,
                                          ),
                                        ),
                                        const SizedBox(width: HcSpace.sm),
                                        Expanded(
                                          child: Text(
                                            location.historicalFacts[idx],
                                            style: HcText.body,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          if (hasStoryPage) ...[
                            const SizedBox(height: HcSpace.lg),
                            enter(
                              HcButton(
                                label: 'Read the Historical Story',
                                icon: Icons.menu_book_rounded,
                                trailingArrow: true,
                                onPressed:
                                    () => Navigator.of(context).pushNamed(
                                      AppRoutes.historicalStory,
                                      arguments: location.id,
                                    ),
                              ),
                            ),
                          ],
                          const SizedBox(height: HcSpace.lg),
                          enter(
                            HcButton(
                              label: 'Ask the AI Guide',
                              icon: Icons.auto_awesome,
                              variant: HcButtonVariant.outline,
                              onPressed:
                                  () => showAiGuideSheet(context, location),
                            ),
                          ),
                          const SizedBox(height: HcSpace.sm),
                          enter(
                            HcButton(
                              label: 'Plan a Visit',
                              icon: Icons.event_outlined,
                              variant: HcButtonVariant.outline,
                              onPressed: () => _planVisit(context, location),
                            ),
                          ),
                          const SizedBox(height: HcSpace.lg),
                          enter(LandmarkChallengeCard(location: location)),
                          if (hasQuestPage) ...[
                            const SizedBox(height: HcSpace.lg),
                            enter(
                              HcButton(
                                label: 'Open Quest',
                                trailingArrow: true,
                                onPressed:
                                    () => Navigator.of(context).pushNamed(
                                      _questRouteName,
                                      arguments: location,
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Picks a date with showDatePicker and saves the visit in SQLite.
Future<void> _planVisit(BuildContext context, Location location) async {
  final db = LocalDatabase.instance;
  final today = DateTime.now();
  final existing = await db.getVisitFor(location.id);
  if (!context.mounted) return;

  final picked = await showDatePicker(
    context: context,
    helpText: 'When will you visit?',
    initialDate:
        existing != null && !existing.visitDate.isBefore(today)
            ? existing.visitDate
            : today,
    firstDate: today,
    lastDate: today.add(const Duration(days: 365)),
  );
  if (picked == null || !context.mounted) return;

  try {
    await db.saveVisit(
      PlannedVisit(
        locationId: location.id,
        locationName: location.name,
        visitDate: picked,
      ),
    );
  } catch (e) {
    debugPrint('Plan a visit failed: $e');
    if (context.mounted) {
      HcFeedback.show(
        context,
        'Could not save your visit.',
        kind: HcFeedbackKind.error,
      );
    }
    return;
  }
  if (!context.mounted) return;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('Visit to ${location.name} planned.'),
        action: SnackBarAction(
          label: 'View',
          onPressed:
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlannedVisitsScreen()),
              ),
        ),
      ),
    );
}

class _HeroImage extends StatelessWidget {
  const _HeroImage({required this.location});
  final Location location;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(HcRadii.card),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Container(
          decoration: BoxDecoration(
            color: HcColors.plum,
            border: Border.all(color: HcColors.goldHairline),
            borderRadius: BorderRadius.circular(HcRadii.card),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                location.image,
                fit: BoxFit.cover,
                errorBuilder:
                    (_, __, ___) => Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [HcColors.plumRaised, HcColors.night],
                        ),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.account_balance_rounded,
                              size: 44,
                              color: HcColors.gold,
                            ),
                            const SizedBox(height: HcSpace.sm),
                            Text(
                              location.category.label.toUpperCase(),
                              style: HcText.eyebrow,
                            ),
                          ],
                        ),
                      ),
                    ),
              ),
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0x8816101A)],
                      stops: [0.55, 1.0],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: HcColors.plumRaised,
        borderRadius: BorderRadius.circular(HcRadii.button),
        border: Border.all(color: HcColors.goldBorder),
      ),
      child: Text(
        label.toUpperCase(),
        style: HcText.eyebrow,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.isFavorite, required this.onTap});

  final bool isFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: isFavorite,
      label: isFavorite ? 'Favorited' : 'Favorite',
      child: Material(
        color:
            isFavorite
                ? HcColors.gold.withValues(alpha: 0.2)
                : HcColors.plumRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HcRadii.button),
          side: BorderSide(
            color: isFavorite ? HcColors.gold : HcColors.goldHairline,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(HcRadii.button),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 16,
                  color: HcColors.goldLight,
                ),
                const SizedBox(width: 6),
                Text(
                  isFavorite ? 'Saved' : 'Favorite',
                  style: HcText.label.copyWith(color: HcColors.goldLight),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
