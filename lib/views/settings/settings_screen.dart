import 'package:flutter/material.dart';

import '../../controllers/auth_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/winged_avatar.dart';
import '../planner/planned_visits_screen.dart';
import '../profile/widgets/profile_backdrop.dart';
import 'widgets/change_email_sheet.dart';
import 'widgets/change_password_sheet.dart';
import 'widgets/delete_account_sheet.dart';

/// Settings: every row performs a real action. No decorative toggles.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await showHcConfirm(
      context,
      title: 'Log out?',
      message: 'You’ll need your email and password to log back in.',
      confirmLabel: 'Log Out',
    );
    if (!ok || !context.mounted) return;
    await AuthScope.read(context).auth.signOut(); // AuthGate returns to Login
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.auth;
    final pc = context.profileController;
    final profile = pc.profile;
    final user = auth.user;
    final osReducesMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      backgroundColor: HcColors.night,
      appBar: AppBar(title: const Text('Settings')),
      body: ProfileBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              HcSpace.lg,
              0,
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
                      // Account summary
                      const SizedBox(height: HcSpace.sm),
                      HcCard(
                        padding: const EdgeInsets.all(HcSpace.md),
                        child: Row(
                          children: [
                            WingedAvatar(
                              imageUrl: profile?.avatarUrl,
                              initials: profile?.initials,
                              size: 56,
                              showWings: false,
                            ),
                            const SizedBox(width: HcSpace.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    profile?.displayName ?? '',
                                    style: HcText.headline,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user?.email ?? '',
                                    style: HcText.caption,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (user?.createdAt != null)
                                    Text(
                                      'Explorer since ${HcDateFormat.monthYear(user!.createdAt!)}',
                                      style: HcText.caption,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const HcSectionLabel('Profile'),
                      _Group(
                        children: [
                          _Tile(
                            icon: Icons.person_outline_rounded,
                            title: 'Edit profile',
                            subtitle: 'Name and username',
                            onTap:
                                () => Navigator.of(
                                  context,
                                ).pushNamed(AppRoutes.editProfile),
                          ),
                          _Tile(
                            icon: Icons.photo_camera_outlined,
                            title: 'Profile photo',
                            subtitle:
                                profile?.hasAvatar == true
                                    ? 'Change or remove your photo'
                                    : 'Add a photo',
                            onTap:
                                () => Navigator.of(
                                  context,
                                ).pushNamed(AppRoutes.editProfile),
                          ),
                        ],
                      ),

                      const HcSectionLabel('Security'),
                      _Group(
                        children: [
                          _Tile(
                            icon: Icons.mail_outline_rounded,
                            title: 'Email address',
                            subtitle:
                                user?.pendingEmail != null
                                    ? 'Pending: ${user!.pendingEmail} – check your inbox'
                                    : (user?.email ?? ''),
                            onTap: () => showChangeEmailSheet(context),
                          ),
                          _Tile(
                            icon: Icons.lock_outline_rounded,
                            title: 'Change password',
                            subtitle: 'Requires your current password',
                            onTap: () => showChangePasswordSheet(context),
                          ),
                        ],
                      ),

                      const HcSectionLabel('Preferences'),
                      _Group(
                        children: [
                          _Tile(
                            icon: Icons.event_note_outlined,
                            title: 'Planned visits',
                            subtitle: 'Saved on this device, works offline',
                            onTap:
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const PlannedVisitsScreen(),
                                  ),
                                ),
                          ),
                          MergeSemantics(
                            child: SwitchListTile(
                              secondary: const Icon(
                                Icons.motion_photos_off_outlined,
                                color: HcColors.gold,
                              ),
                              title: Text(
                                'Reduce motion',
                                style: HcText.bodyStrong,
                              ),
                              subtitle: Text(
                                osReducesMotion
                                    ? 'Already reduced by your device’s accessibility settings'
                                    : 'Turn off 3D intro spins, parallax and transitions. Synced to your account.',
                                style: HcText.caption,
                              ),
                              value: osReducesMotion || pc.reduceMotion,
                              onChanged:
                                  profile == null || osReducesMotion
                                      ? null
                                      : (v) async {
                                        try {
                                          await AuthScope.read(
                                            context,
                                          ).profile.setReduceMotion(v);
                                        } on AuthFailure catch (f) {
                                          if (context.mounted) {
                                            HcFeedback.error(
                                              context,
                                              f.message,
                                            );
                                          }
                                        }
                                      },
                            ),
                          ),
                        ],
                      ),

                      const HcSectionLabel('Session'),
                      HcButton(
                        key: const Key('settings_logout'),
                        label: 'Log Out',
                        icon: Icons.logout_rounded,
                        variant: HcButtonVariant.outline,
                        onPressed: () => _logout(context),
                      ),

                      const HcSectionLabel('Danger zone'),
                      HcCard(
                        padding: const EdgeInsets.all(HcSpace.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Delete account', style: HcText.bodyStrong),
                            const SizedBox(height: 4),
                            Text(
                              'Permanently deletes your account, profile and photo. '
                              'Data from other features linked to your account is removed too. This can’t be undone.',
                              style: HcText.caption,
                            ),
                            const SizedBox(height: HcSpace.md),
                            HcButton(
                              key: const Key('settings_delete'),
                              label: 'Delete Account',
                              icon: Icons.delete_forever_outlined,
                              variant: HcButtonVariant.danger,
                              onPressed: () => showDeleteAccountSheet(context),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => HcCard(
    padding: const EdgeInsets.symmetric(vertical: 4),
    // A transparent Material gives the tiles their own ink surface, so taps
    // show a ripple instead of being hidden by the card's coloured box.
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: 56),
            children[i],
          ],
        ],
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 60,
    leading: Icon(icon, color: HcColors.gold),
    title: Text(title, style: HcText.bodyStrong),
    subtitle: Text(
      subtitle,
      style: HcText.caption,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: const Icon(Icons.chevron_right_rounded, color: HcColors.sand),
    onTap: onTap,
  );
}
