import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../controllers/collection_controller.dart';
import '../../../controllers/collection_scope.dart';
import '../../../controllers/gamification_scope.dart';
import '../../../core/constants/cairo_locations.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_button.dart';
import '../../../core/widgets/hc_surfaces.dart';
import '../../../models/location.dart';
import '../../quests/widgets/quest_widgets.dart';

/// Accepts what Member 2's routes accept: a [Location] or a location id.
Location? resolveLocationArg(Object? args) => switch (args) {
  final Location loc => loc,
  final String id => CairoLocations.byId(id),
  _ => null,
};

/// Opens Member 4's pages. Keeps route names and arguments in one place.
abstract final class CollectionNav {
  static Future<void> story(BuildContext c, Location l) =>
      Navigator.of(c).pushNamed(AppRoutes.historicalStory, arguments: l.id);

  static Future<void> discovery(BuildContext c, Location l) =>
      Navigator.of(c).pushNamed(AppRoutes.discoveryDetails, arguments: l.id);

  static Future<void> details(BuildContext c, Location l) =>
      Navigator.of(c).pushNamed(AppRoutes.collectionDetails, arguments: l.id);

  static Future<void> discovered(BuildContext c) =>
      Navigator.of(c).pushNamed(AppRoutes.discoveredLocations);

  static Future<void> saved(BuildContext c) =>
      Navigator.of(c).pushNamed(AppRoutes.savedLocations);

  static Future<void> photos(BuildContext c, {Location? location}) =>
      Navigator.of(
        c,
      ).pushNamed(AppRoutes.photoMemories, arguments: location?.id);

  /// Member 2's Location Details.
  static Future<void> locationDetails(BuildContext c, Location l) =>
      Navigator.of(c).pushNamed(AppRoutes.locationDetails, arguments: l);
}

/// App-bar button that returns to Home (the main tabs) in one tap, however
/// deep the explorer has navigated.
class CollectionHomeButton extends StatelessWidget {
  const CollectionHomeButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Home',
        icon: const Icon(Icons.home_rounded, color: HcColors.gold),
        onPressed: () {
          HapticFeedback.selectionClick();
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      );
}

/// Saves or unsaves [location], with the same feedback and the same
/// first-time XP (Member 5) as the heart on Member 2's Location Details.
Future<void> toggleSavedLocation(
  BuildContext context,
  Location location,
) async {
  final collection = CollectionScope.read(context);
  HapticFeedback.selectionClick();
  try {
    final saved = await collection.toggleSaved(location.id);
    if (!context.mounted) return;
    if (saved) {
      // Idempotent: Member 5 only rewards a landmark's first save.
      final scope = GamificationScope.maybeOf(context);
      try {
        await scope?.gamification.recordLandmarkFavorited(location);
      } catch (_) {
        // Saving worked; a missing bonus must not undo it.
      }
    }
    if (!context.mounted) return;
    HcFeedback.show(
      context,
      saved
          ? '${location.name} saved for later.'
          : '${location.name} removed from saved locations.',
      kind: saved ? HcFeedbackKind.success : HcFeedbackKind.info,
    );
  } on AppException catch (e) {
    if (context.mounted) HcFeedback.error(context, e.message);
  }
}

/// A landmark photo from Member 2's asset images, with a safe fallback.
class LandmarkImage extends StatelessWidget {
  const LandmarkImage({
    super.key,
    required this.location,
    this.aspectRatio = 16 / 10,
    this.radius = HcRadii.card,
    this.dim = false,
  });

  final Location location;
  final double aspectRatio;
  final double radius;

  /// Desaturates the picture, used for landmarks not discovered yet.
  final bool dim;

  @override
  Widget build(BuildContext context) {
    Widget image = Image.asset(
      location.image,
      fit: BoxFit.cover,
      semanticLabel: location.name,
      errorBuilder:
          (_, __, ___) => Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [HcColors.plumRaised, HcColors.night],
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.account_balance_rounded,
                size: 40,
                color: HcColors.gold,
              ),
            ),
          ),
    );
    if (dim) {
      image = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.45, 0.35, 0.10, 0, 0, //
          0.30, 0.50, 0.10, 0, 0,
          0.30, 0.30, 0.25, 0, 0,
          0, 0, 0, 1, 0,
        ]),
        child: image,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Container(
          decoration: BoxDecoration(
            color: HcColors.plum,
            border: Border.all(color: HcColors.goldHairline),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              image,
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

/// Discovered / Undiscovered chip. Icon + text, never colour alone.
class DiscoveryChip extends StatelessWidget {
  const DiscoveryChip({super.key, required this.discovered});
  final bool discovered;

  @override
  Widget build(BuildContext context) => QuestChip(
    label: discovered ? 'Discovered' : 'Undiscovered',
    icon: discovered ? Icons.verified_rounded : Icons.lock_outline_rounded,
    color: discovered ? HcColors.success : HcColors.sandMuted,
    filled: discovered,
  );
}

/// Small heart that saves or unsaves a landmark (same look as Member 2).
class SaveHeartButton extends StatelessWidget {
  const SaveHeartButton({
    super.key,
    required this.location,
    this.compact = true,
  });

  final Location location;

  /// Icon only (cards) versus icon + label (headers).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final collection = context.collection;
    final saved = collection.isSaved(location.id);
    final busy = collection.isBusy('save:${location.id}');
    final icon = Icon(
      saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: compact ? 20 : 16,
      color: saved ? HcColors.goldLight : HcColors.gold,
    );
    return Semantics(
      button: true,
      toggled: saved,
      label:
          saved
              ? 'Remove ${location.name} from saved locations'
              : 'Save ${location.name}',
      child:
          compact
              ? IconButton(
                tooltip: saved ? 'Remove from saved' : 'Save for later',
                icon: icon,
                onPressed:
                    busy ? null : () => toggleSavedLocation(context, location),
              )
              : Material(
                color:
                    saved
                        ? HcColors.gold.withValues(alpha: 0.2)
                        : HcColors.plumRaised,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(HcRadii.button),
                  side: BorderSide(
                    color: saved ? HcColors.gold : HcColors.goldHairline,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(HcRadii.button),
                  onTap:
                      busy
                          ? null
                          : () => toggleSavedLocation(context, location),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        icon,
                        const SizedBox(width: 6),
                        Text(
                          saved ? 'Saved' : 'Save',
                          style: HcText.label.copyWith(
                            color: HcColors.goldLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
    );
  }
}

/// Collectible-style landmark card used by every list in the module.
class CollectionLocationCard extends StatelessWidget {
  const CollectionLocationCard({
    super.key,
    required this.location,
    required this.onTap,
    this.footer,
    this.subtitle,
  });

  final Location location;
  final VoidCallback onTap;

  /// Extra rows under the description (dates, quest, action buttons).
  final Widget? footer;

  /// Overrides the short description.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final collection = context.collection;
    final discovered = collection.isDiscovered(location.id);
    return Semantics(
      container: true,
      label:
          '${location.name}, ${discovered ? 'discovered' : 'undiscovered'}'
          '${collection.isSaved(location.id) ? ', saved' : ''}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(HcRadii.card),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              color: HcColors.plum,
              borderRadius: BorderRadius.circular(HcRadii.card),
              border: Border.all(
                color: discovered ? HcColors.goldBorder : HcColors.goldHairline,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  children: [
                    LandmarkImage(
                      location: location,
                      aspectRatio: 16 / 8,
                      dim: !discovered,
                    ),
                    Positioned(
                      left: HcSpace.sm + 4,
                      top: HcSpace.sm + 4,
                      child: DiscoveryChip(discovered: discovered),
                    ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: HcColors.night.withValues(alpha: 0.6),
                        ),
                        child: SaveHeartButton(location: location),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(HcSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(location.name, style: HcText.headline),
                      const SizedBox(height: HcSpace.xs),
                      Text(
                        subtitle ?? location.description,
                        style: HcText.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (footer != null) ...[
                        const SizedBox(height: HcSpace.sm),
                        footer!,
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
  }
}

/// Icon + number + label tile (progress, saved, photos...).
class CollectionStatTile extends StatelessWidget {
  const CollectionStatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: '$value $label',
      child: Material(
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
                Icon(icon, size: 20, color: HcColors.gold),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: HcText.headline.copyWith(color: HcColors.goldLight),
                ),
                const SizedBox(height: 2),
                Text(label, style: HcText.caption, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown at the top of a list when the collection couldn't be loaded.
class CollectionLoadError extends StatelessWidget {
  const CollectionLoadError({super.key, required this.controller});
  final CollectionController controller;

  @override
  Widget build(BuildContext context) {
    final error = controller.loadError;
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: HcSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HcInlineMessage(message: error.message),
          const SizedBox(height: HcSpace.sm),
          HcButton(
            label: 'Try again',
            variant: HcButtonVariant.outline,
            onPressed: controller.load,
          ),
        ],
      ),
    );
  }
}

/// Friendly empty state with an icon, a message and an optional action.
class CollectionEmptyState extends StatelessWidget {
  const CollectionEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => HcCard(
    translucent: true,
    blur: false,
    child: Column(
      children: [
        Icon(icon, size: 40, color: HcColors.gold),
        const SizedBox(height: HcSpace.sm),
        Text(title, style: HcText.headline, textAlign: TextAlign.center),
        const SizedBox(height: HcSpace.xs),
        Text(message, style: HcText.body, textAlign: TextAlign.center),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: HcSpace.md),
          HcButton(
            label: actionLabel!,
            variant: HcButtonVariant.outline,
            onPressed: onAction,
          ),
        ],
      ],
    ),
  );
}

/// Centered spinner used while the collection first loads.
class CollectionLoading extends StatelessWidget {
  const CollectionLoading({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: CircularProgressIndicator(
      color: HcColors.gold,
      semanticsLabel: 'Loading your collection',
    ),
  );
}

/// Safe state for a missing or unknown landmark (never a crash).
class CollectionMissingView extends StatelessWidget {
  const CollectionMissingView({super.key});

  @override
  Widget build(BuildContext context) => QuestScaffold(
    title: 'Landmark',
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(HcSpace.lg),
        child: CollectionEmptyState(
          icon: Icons.explore_off_rounded,
          title: 'Landmark not found',
          message:
              'This landmark isn’t available. Go back and pick one from '
              'your collection.',
          actionLabel: 'Back',
          onAction: () => Navigator.of(context).maybePop(),
        ),
      ),
    ),
  );
}

/// A labelled row: "Discovered  14 March 2026".
class CollectionInfoRow extends StatelessWidget {
  const CollectionInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: HcColors.gold),
        const SizedBox(width: HcSpace.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(), style: HcText.eyebrow),
              const SizedBox(height: 2),
              Text(
                value,
                style: HcText.bodyStrong.copyWith(
                  color: valueColor ?? HcColors.ivory,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
