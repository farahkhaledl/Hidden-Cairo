import 'package:flutter/material.dart';

import '../../../controllers/collection_scope.dart';
import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../models/collection/collection_models.dart';

/// A user's private photo memory, loaded through a short-lived signed URL.
/// Shows a spinner while loading and a quiet icon if the photo can't load,
/// so one bad photo never breaks a page.
class PhotoMemoryImage extends StatelessWidget {
  const PhotoMemoryImage({
    super.key,
    required this.photo,
    this.fit = BoxFit.cover,
    this.radius = HcRadii.field,
  });

  final PhotoMemory photo;
  final BoxFit fit;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = context.collection.photoUrl(photo);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: HcColors.plumRaised,
        child:
            url == null || url.isEmpty
                ? const _Placeholder()
                : Image.network(
                  url,
                  fit: fit,
                  width: double.infinity,
                  height: double.infinity,
                  loadingBuilder:
                      (context, child, progress) =>
                          progress == null
                              ? child
                              : const Center(
                                child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: HcColors.gold,
                                  ),
                                ),
                              ),
                  errorBuilder: (_, __, ___) => const _Placeholder(),
                ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => const Center(
    child: Icon(
      Icons.image_not_supported_outlined,
      color: HcColors.sandMuted,
      size: 28,
    ),
  );
}
