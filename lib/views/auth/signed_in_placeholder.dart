import 'package:flutter/material.dart';

import '../../controllers/auth_scope.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/cairo_backdrop.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/winged_avatar.dart';

/// TEMPORARY landing screen after login, until Member 2's Home / app shell
/// exists. Replace it by passing the real Home to `AuthGate.signedInBuilder`
/// in `app.dart`. It only links into Member 1's screens.
class SignedInPlaceholder extends StatelessWidget {
  const SignedInPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.currentProfile;
    return Scaffold(
      backgroundColor: HcColors.night,
      body: Stack(
        children: [
          const Positioned.fill(child: CairoBackdrop(skylineHeight: .32)),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(HcSpace.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WingedAvatar(
                      imageUrl: p?.avatarUrl,
                      initials: p?.initials,
                      size: 88,
                    ),
                    const SizedBox(height: HcSpace.md),
                    Text(
                      'Welcome, ${p?.displayName ?? 'explorer'}',
                      textAlign: TextAlign.center,
                      style: HcText.title,
                    ),
                    const SizedBox(height: HcSpace.sm),
                    Text(
                      'The map and quests are on their way.',
                      textAlign: TextAlign.center,
                      style: HcText.body,
                    ),
                    const SizedBox(height: HcSpace.xl),
                    HcButton(
                      label: 'My Profile',
                      trailingArrow: true,
                      onPressed:
                          () => Navigator.of(
                            context,
                          ).pushNamed(AppRoutes.profile),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
