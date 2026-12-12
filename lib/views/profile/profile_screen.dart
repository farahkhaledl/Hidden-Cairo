import 'package:flutter/material.dart';

import '../../controllers/auth_scope.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/pyramid_emblem_3d.dart';
import '../../core/widgets/winged_avatar.dart';
import '../../models/user_profile.dart';
import 'profile_extensions.dart';
import 'widgets/profile_backdrop.dart';

const profileAvatarHeroTag = 'hc-profile-avatar';

/// "My Profile". Identity + account information owned by Member 1, plus
/// slots where other modules render level, stats and collections.
///
/// Set [embedded] when used as a tab inside the app shell's bottom
/// navigation (hides the back button).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final pc = context.profileController;
    final auth = context.auth;
    final profile = pc.profile;

    Widget body;
    if (profile == null && pc.loadError != null) {
      body = _ErrorState(message: pc.loadError!.message, onRetry: pc.load);
    } else if (profile == null) {
      body = const _LoadingState();
    } else {
      body = RefreshIndicator(
        color: HcColors.gold,
        backgroundColor: HcColors.plum,
        onRefresh: pc.load,
        child: _ProfileContent(
          profile: profile,
          memberSince: profile.createdAt ?? auth.user?.createdAt,
          emailVerified: auth.user?.emailConfirmed ?? false,
          pendingEmail: auth.user?.pendingEmail,
        ),
      );
    }

    return Scaffold(
      backgroundColor: HcColors.night,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: !embedded,
        title: const Text('My Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined, color: HcColors.gold),
            onPressed:
                () => Navigator.of(context).pushNamed(AppRoutes.settings),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ProfileBackdrop(
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: HcMotion.of(context, HcMotion.medium),
            child: KeyedSubtree(key: ValueKey(body.runtimeType), child: body),
          ),
        ),
      ),
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({
    required this.profile,
    required this.memberSince,
    required this.emailVerified,
    required this.pendingEmail,
  });

  final UserProfile profile;
  final DateTime? memberSince;
  final bool emailVerified;
  final String? pendingEmail;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final avatarSize = width < 360 ? 96.0 : 116.0;
    final missingName = profile.fullName == null;

    var i = 0;
    Widget enter(Widget w) => HcEntrance(index: i++, child: w);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        HcSpace.lg,
        HcSpace.md,
        HcSpace.lg,
        HcSpace.xxl,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                enter(
                  Center(
                    child: GestureDetector(
                      onTap:
                          () => Navigator.of(
                            context,
                          ).pushNamed(AppRoutes.editProfile),
                      child: WingedAvatar(
                        imageUrl: profile.avatarUrl,
                        initials: profile.initials,
                        size: avatarSize,
                        heroTag: profileAvatarHeroTag,
                        semanticLabel:
                            profile.hasAvatar
                                ? 'Profile photo of ${profile.displayName}'
                                : 'No profile photo. Double tap to edit your profile.',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: HcSpace.sm),
                enter(
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Semantics(
                          header: true,
                          child: Text(
                            profile.displayName,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 2,
                            style: HcText.title,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit profile',
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: HcColors.gold,
                        ),
                        onPressed:
                            () => Navigator.of(
                              context,
                            ).pushNamed(AppRoutes.editProfile),
                      ),
                    ],
                  ),
                ),
                if (profile.username != null)
                  enter(
                    Text(
                      '@${profile.username}',
                      textAlign: TextAlign.center,
                      style: HcText.body.copyWith(color: HcColors.gold),
                    ),
                  ),

                // Member 5 (level/XP) renders here once registered.
                ...ProfileExtensions.build(
                  ProfileSlot.header,
                  context,
                  profile,
                ).map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(top: HcSpace.md),
                    child: w,
                  ),
                ),

                if (missingName) ...[
                  const SizedBox(height: HcSpace.lg),
                  enter(
                    _CompleteProfilePrompt(
                      onTap:
                          () => Navigator.of(
                            context,
                          ).pushNamed(AppRoutes.editProfile),
                    ),
                  ),
                ],

                if (ProfileExtensions.has(ProfileSlot.stats)) ...[
                  const SizedBox(height: HcSpace.lg),
                  Row(
                    children: [
                      for (final (n, w)
                          in ProfileExtensions.build(
                            ProfileSlot.stats,
                            context,
                            profile,
                          ).indexed) ...[
                        if (n > 0) const SizedBox(width: HcSpace.sm),
                        Expanded(child: w),
                      ],
                    ],
                  ),
                ],

                const HcSectionLabel('Account'),
                enter(
                  HcCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: HcSpace.md,
                      vertical: HcSpace.sm,
                    ),
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.mail_outline_rounded,
                          label: 'Email',
                          value: profile.email,
                          trailing: Tooltip(
                            message:
                                emailVerified ? 'Verified' : 'Not verified',
                            child: Icon(
                              emailVerified
                                  ? Icons.verified_rounded
                                  : Icons.error_outline_rounded,
                              size: 18,
                              color:
                                  emailVerified
                                      ? HcColors.success
                                      : HcColors.warning,
                              semanticLabel:
                                  emailVerified ? 'Verified' : 'Not verified',
                            ),
                          ),
                        ),
                        if (pendingEmail != null) ...[
                          const Divider(),
                          _InfoRow(
                            icon: Icons.schedule_rounded,
                            label: 'Pending email change',
                            value:
                                '$pendingEmail – confirm via the link we sent',
                          ),
                        ],
                        const Divider(),
                        _InfoRow(
                          icon: Icons.alternate_email_rounded,
                          label: 'Username',
                          value:
                              profile.username == null
                                  ? 'Not set'
                                  : '@${profile.username}',
                          muted: profile.username == null,
                        ),
                        if (memberSince != null) ...[
                          const Divider(),
                          _InfoRow(
                            icon: Icons.event_outlined,
                            label: 'Explorer since',
                            value: HcDateFormat.monthYear(memberSince!),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Member 4 (collections) and others render here.
                ...ProfileExtensions.build(
                  ProfileSlot.sections,
                  context,
                  profile,
                ).map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(top: HcSpace.lg),
                    child: w,
                  ),
                ),

                const SizedBox(height: HcSpace.lg),
                enter(
                  HcButton(
                    label: 'Edit Profile',
                    icon: Icons.edit_outlined,
                    onPressed:
                        () => Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.editProfile),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
    this.muted = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;
  final bool muted;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: HcColors.gold),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: HcText.caption),
                const SizedBox(height: 2),
                Text(
                  value,
                  style:
                      muted
                          ? HcText.body.copyWith(color: HcColors.sandMuted)
                          : HcText.bodyStrong,
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    ),
  );
}

class _CompleteProfilePrompt extends StatelessWidget {
  const _CompleteProfilePrompt({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => HcCard(
    child: Row(
      children: [
        const Icon(Icons.auto_awesome_outlined, color: HcColors.goldLight),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Complete your profile', style: HcText.bodyStrong),
              const SizedBox(height: 2),
              Text(
                'Add your name and a photo so fellow explorers recognise you.',
                style: HcText.caption,
              ),
            ],
          ),
        ),
        TextButton(onPressed: onTap, child: const Text('Add')),
      ],
    ),
  );
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      liveRegion: true,
      label: 'Loading profile',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PyramidEmblem3D(size: 72, interactive: false),
          const SizedBox(height: HcSpace.md),
          Text('Unrolling your scroll…', style: HcText.body),
        ],
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(HcSpace.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 44, color: HcColors.sand),
          const SizedBox(height: HcSpace.md),
          Text('Couldn’t load your profile', style: HcText.headline),
          const SizedBox(height: HcSpace.sm),
          Text(message, textAlign: TextAlign.center, style: HcText.body),
          const SizedBox(height: HcSpace.lg),
          HcButton(label: 'Try Again', expand: false, onPressed: onRetry),
        ],
      ),
    ),
  );
}
