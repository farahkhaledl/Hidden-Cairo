import 'package:flutter/material.dart';

import '../../../core/theme/hc_colors.dart';
import '../../../core/theme/hc_motion.dart';
import '../../../core/theme/hc_theme.dart';
import '../../../core/theme/hc_typography.dart';
import '../../../core/widgets/cairo_backdrop.dart';
import '../../../core/widgets/pyramid_emblem_3d.dart';
import '../../../core/widgets/hc_surfaces.dart';

/// Shared frame for Login / Register / Forgot / Reset:
/// night-time Cairo skyline, 3D emblem, serif title, frosted form card.
///
/// Keyboard: the scaffold does not resize (so the skyline isn't squashed);
/// content gets bottom padding for the keyboard instead, and the skyline
/// layers sink with parallax while it is open.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
    this.showBack = false,
    this.showBrand = false,
    this.onBack,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? footer;
  final bool showBack;

  /// Large "Hidden Cairo" wordmark (Login only).
  final bool showBrand;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final keyboardOpen = keyboard > 0;
    final compact = mq.size.height < 700 || keyboardOpen;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: HcColors.night,
      body: Stack(
        children: [
          Positioned.fill(
            child: CairoBackdrop(depthShift: keyboardOpen ? 1 : 0),
          ),
          SafeArea(
            child: Column(
              children: [
                if (showBack)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, top: 4),
                      child: IconButton(
                        tooltip: 'Back',
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: HcColors.ivory,
                          size: 20,
                        ),
                        onPressed:
                            onBack ?? () => Navigator.of(context).maybePop(),
                      ),
                    ),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder:
                        (context, c) => SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.fromLTRB(
                            HcSpace.lg,
                            showBack ? 0 : HcSpace.lg,
                            HcSpace.lg,
                            HcSpace.lg + keyboard,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: (c.maxHeight -
                                      HcSpace.lg * 2 -
                                      keyboard)
                                  .clamp(0.0, double.infinity),
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 460,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AnimatedSize(
                                      duration: HcMotion.of(
                                        context,
                                        HcMotion.medium,
                                      ),
                                      curve: HcMotion.enter,
                                      child:
                                          compact
                                              ? const PyramidEmblem3D(
                                                size: 64,
                                                interactive: false,
                                              )
                                              : const PyramidEmblem3D(
                                                size: 116,
                                              ),
                                    ),
                                    const SizedBox(height: HcSpace.sm),
                                    if (showBrand && !keyboardOpen) ...[
                                      Semantics(
                                        header: true,
                                        child: Text(
                                          'Hidden\nCairo',
                                          textAlign: TextAlign.center,
                                          style: HcText.brand,
                                        ),
                                      ),
                                      const SizedBox(height: HcSpace.sm),
                                    ],
                                    HcEntrance(
                                      child: Column(
                                        children: [
                                          Semantics(
                                            header: !showBrand,
                                            child: Text(
                                              title,
                                              textAlign: TextAlign.center,
                                              style:
                                                  showBrand
                                                      ? HcText.body.copyWith(
                                                        color: HcColors.ivory,
                                                        fontSize: 16,
                                                      )
                                                      : HcText.title,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            subtitle,
                                            textAlign: TextAlign.center,
                                            style: HcText.body,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: HcSpace.lg),
                                    HcEntrance(
                                      index: 1,
                                      child: HcCard(
                                        translucent: true,
                                        child: child,
                                      ),
                                    ),
                                    if (footer != null) ...[
                                      const SizedBox(height: HcSpace.md),
                                      HcEntrance(index: 2, child: footer!),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Don't have an account? Register" style footer link.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });
  final String prompt;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(prompt, style: HcText.body),
      TextButton(onPressed: onTap, child: Text(action)),
    ],
  );
}
