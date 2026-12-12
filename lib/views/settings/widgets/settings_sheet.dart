import 'package:flutter/material.dart';

import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';

/// Keyboard-aware bottom sheet frame for the settings forms.
Future<T?> showSettingsSheet<T>(
  BuildContext context, {
  required String title,
  required String description,
  required Widget Function(BuildContext sheetContext) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder:
        (ctx) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              HcSpace.lg,
              0,
              HcSpace.lg,
              HcSpace.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: HcText.headline),
                ),
                const SizedBox(height: 6),
                Text(description, style: HcText.body),
                const SizedBox(height: HcSpace.lg),
                builder(ctx),
              ],
            ),
          ),
        ),
  );
}
