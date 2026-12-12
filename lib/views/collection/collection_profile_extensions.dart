import 'package:flutter/material.dart';

import '../../controllers/collection_scope.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../profile/profile_extensions.dart';

/// Plugs Member 4's "My Cairo Collection" preview into Member 1's
/// `ProfileScreen` through the `sections` slot, without editing its code.
void registerCollectionProfileExtensions() {
  ProfileExtensions.register(
    ProfileSlot.sections,
    id: 'collection.preview',
    order: 10,
    builder: (context, profile) {
      final c = CollectionScope.maybeOf(context);
      if (c == null) return const SizedBox.shrink();
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(HcRadii.card),
          onTap: () => Navigator.of(context).pushNamed(AppRoutes.collection),
          child: HcCard(
            translucent: true,
            blur: false,
            child: Row(
              children: [
                const Icon(
                  Icons.collections_bookmark_rounded,
                  color: HcColors.gold,
                  size: 28,
                ),
                const SizedBox(width: HcSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('My Cairo Collection', style: HcText.bodyStrong),
                      const SizedBox(height: 2),
                      Text(
                        '${c.discoveredCount} of ${c.totalCount} discovered · '
                        '${c.savedCount} saved · ${c.photoCount} photos',
                        style: HcText.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: HcColors.goldLight,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
