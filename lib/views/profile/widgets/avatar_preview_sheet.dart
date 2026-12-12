import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/hc_button.dart';
import '../../../core/widgets/winged_avatar.dart';

/// Shows the picked photo inside the real winged frame before uploading.
/// Returns true if the user confirms.
Future<bool> showAvatarPreview(BuildContext context, Uint8List bytes) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder:
        (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              HcSpace.lg,
              0,
              HcSpace.lg,
              HcSpace.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Looking good?', style: HcText.headline),
                const SizedBox(height: 4),
                Text(
                  'This is how fellow explorers will see you.',
                  style: HcText.body,
                ),
                const SizedBox(height: HcSpace.lg),
                WingedAvatar(
                  previewBytes: bytes,
                  size: 120,
                  semanticLabel: 'Selected photo preview',
                ),
                const SizedBox(height: HcSpace.lg),
                Row(
                  children: [
                    Expanded(
                      child: HcButton(
                        label: 'Cancel',
                        variant: HcButtonVariant.outline,
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                    ),
                    const SizedBox(width: HcSpace.sm),
                    Expanded(
                      child: HcButton(
                        label: 'Use Photo',
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
  );
  return result ?? false;
}
