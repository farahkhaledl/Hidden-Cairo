import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../controllers/auth_scope.dart';
import '../../controllers/profile_controller.dart';
import '../../core/errors/app_exception.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/image_validator.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../core/widgets/hc_text_field.dart';
import '../../core/widgets/winged_avatar.dart';
import '../../models/user_profile.dart';
import '../../services/image_picker_service.dart';
import 'profile_screen.dart' show profileAvatarHeroTag;
import 'widgets/avatar_preview_sheet.dart';
import 'widgets/profile_backdrop.dart';

enum _UsernameCheck { idle, checking, available, taken }

class EditProfileScreen extends StatefulWidget {
  EditProfileScreen({super.key, ImagePickerService? picker})
    : picker = picker ?? DeviceImagePickerService();

  final ImagePickerService picker;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shakeKey = GlobalKey<HcShakeState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _usernameFocus = FocusNode();

  UserProfile? _initial;
  bool _saving = false;
  bool _saved = false;
  String? _formError;
  _UsernameCheck _usernameCheck = _UsernameCheck.idle;
  Timer? _debounce;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = context.currentProfile;
    if (_initial == null && p != null) {
      _initial = p;
      _name.text = p.fullName ?? '';
      _username.text = p.username ?? '';
      _name.addListener(_onChanged);
      _username.addListener(_onUsernameChanged);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _name.dispose();
    _username.dispose();
    _usernameFocus.dispose();
    super.dispose();
  }

  ProfileUpdate get _update =>
      ProfileUpdate(fullName: _name.text, username: _username.text);

  bool get _dirty => _initial != null && _update.differsFrom(_initial!);

  void _onChanged() => setState(() {
    _saved = false;
    _formError = null;
  });

  void _onUsernameChanged() {
    _onChanged();
    _debounce?.cancel();
    final value = _username.text.trim().toLowerCase();
    if (value.isEmpty ||
        value == _initial?.username ||
        Validators.optionalUsername(value) != null) {
      setState(() => _usernameCheck = _UsernameCheck.idle);
      return;
    }
    setState(() => _usernameCheck = _UsernameCheck.checking);
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final ok = await AuthScope.read(
        context,
      ).profile.isUsernameAvailable(value);
      if (!mounted || _username.text.trim().toLowerCase() != value) return;
      setState(
        () =>
            _usernameCheck =
                ok ? _UsernameCheck.available : _UsernameCheck.taken,
      );
    });
  }

  Future<void> _save() async {
    if (_saving || !_dirty) return;
    if (!_formKey.currentState!.validate() ||
        _usernameCheck == _UsernameCheck.taken) {
      _shakeKey.currentState?.shake();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      await AuthScope.read(context).profile.save(_update);
      if (!mounted) return;
      setState(() {
        _initial = context.currentProfile;
        _saved = true;
      });
      HcFeedback.success(context, 'Profile saved.');
    } on AuthFailure catch (f) {
      if (!mounted) return;
      setState(() {
        _formError = f.message;
        if (f.kind == AuthFailureKind.usernameTaken) {
          _usernameCheck = _UsernameCheck.taken;
        }
      });
      _shakeKey.currentState?.shake();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmDiscard() => showHcConfirm(
    context,
    title: 'Discard changes?',
    message: 'Your edits to your profile haven’t been saved.',
    confirmLabel: 'Discard',
    cancelLabel: 'Keep editing',
    destructive: true,
  );

  // ---- Photo -----------------------------------------------------------

  Future<void> _openPhotoSheet() async {
    final hasPhoto = context.currentProfile?.hasAvatar ?? false;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder:
          (ctx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                HcSpace.md,
                0,
                HcSpace.md,
                HcSpace.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Profile photo', style: HcText.headline),
                  const SizedBox(height: HcSpace.md),
                  const _SheetAction(
                    icon: Icons.photo_camera_outlined,
                    label: 'Take a photo',
                    value: 'camera',
                  ),
                  const _SheetAction(
                    icon: Icons.photo_library_outlined,
                    label: 'Choose from gallery',
                    value: 'gallery',
                  ),
                  if (hasPhoto)
                    const _SheetAction(
                      icon: Icons.delete_outline_rounded,
                      label: 'Remove photo',
                      value: 'remove',
                      destructive: true,
                    ),
                ],
              ),
            ),
          ),
    );
    if (!mounted || action == null) return;
    if (action == 'remove') return _removePhoto();
    await _pickAndUpload(
      action == 'camera' ? PhotoSource.camera : PhotoSource.gallery,
    );
  }

  Future<void> _pickAndUpload(PhotoSource source) async {
    Uint8List? bytes;
    try {
      bytes = await widget.picker.pick(source);
    } catch (_) {
      if (mounted) {
        HcFeedback.error(
          context,
          'Couldn’t open the ${source == PhotoSource.camera ? 'camera' : 'photo library'}. Check app permissions in Settings.',
        );
      }
      return;
    }
    if (bytes == null || !mounted) return; // cancelled

    try {
      AvatarImageValidator.validate(bytes); // instant feedback before preview
    } on AuthFailure catch (f) {
      HcFeedback.error(context, f.message);
      return;
    }

    final confirmed = await showAvatarPreview(context, bytes);
    if (!confirmed || !mounted) return;

    try {
      await AuthScope.read(context).profile.uploadAvatar(bytes);
      if (mounted) HcFeedback.success(context, 'Photo updated.');
    } on AuthFailure catch (f) {
      if (mounted) HcFeedback.error(context, f.message);
    }
  }

  Future<void> _removePhoto() async {
    final ok = await showHcConfirm(
      context,
      title: 'Remove photo?',
      message: 'Your profile will show your initials instead.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await AuthScope.read(context).profile.removeAvatar();
      if (mounted) HcFeedback.success(context, 'Photo removed.');
    } on AuthFailure catch (f) {
      if (mounted) HcFeedback.error(context, f.message);
    }
  }

  // ---- UI --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final pc = context.profileController;
    final profile = pc.profile;

    return PopScope(
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        // Navigator.pop() bypasses PopScope, so this closes the screen.
        if (await _confirmDiscard()) nav.pop();
      },
      child: Scaffold(
        backgroundColor: HcColors.night,
        appBar: AppBar(title: const Text('Edit Profile')),
        body: ProfileBackdrop(
          child:
              profile == null
                  ? const Center(child: CircularProgressIndicator())
                  : SafeArea(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(
                        HcSpace.lg,
                        HcSpace.sm,
                        HcSpace.lg,
                        HcSpace.xxl,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _avatarEditor(profile, pc.avatarOp),
                              const SizedBox(height: HcSpace.lg),
                              HcShake(key: _shakeKey, child: _form(profile)),
                              const SizedBox(height: HcSpace.lg),
                              _SaveButton(
                                saving: _saving,
                                saved: _saved && !_dirty,
                                onPressed:
                                    _dirty &&
                                            _usernameCheck !=
                                                _UsernameCheck.checking
                                        ? _save
                                        : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
        ),
      ),
    );
  }

  Widget _avatarEditor(UserProfile profile, AvatarOp op) {
    final busy = op != AvatarOp.none;
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            WingedAvatar(
              imageUrl: profile.avatarUrl,
              initials: profile.initials,
              size: 112,
              heroTag: profileAvatarHeroTag,
              showWings: false,
            ),
            if (busy)
              SizedBox.square(
                dimension: 128,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  semanticsLabel:
                      op == AvatarOp.uploading
                          ? 'Uploading photo'
                          : 'Removing photo',
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Material(
                color: HcColors.gold,
                shape: const CircleBorder(
                  side: BorderSide(color: HcColors.plumDeep, width: 3),
                ),
                child: IconButton(
                  tooltip: 'Change profile photo',
                  onPressed: busy ? null : _openPhotoSheet,
                  icon: const Icon(
                    Icons.photo_camera_rounded,
                    color: HcColors.plumDeep,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: HcSpace.sm),
        AnimatedSwitcher(
          duration: HcMotion.of(context, HcMotion.fast),
          child: Text(
            switch (op) {
              AvatarOp.uploading => 'Uploading photo…',
              AvatarOp.removing => 'Removing photo…',
              AvatarOp.none => 'JPG, PNG or WebP · up to 2 MB',
            },
            key: ValueKey(op),
            style: HcText.caption,
          ),
        ),
      ],
    );
  }

  Widget _form(UserProfile profile) {
    final Widget? usernameStatus = switch (_usernameCheck) {
      _UsernameCheck.idle => null,
      _UsernameCheck.checking => const SizedBox.square(
        dimension: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      _UsernameCheck.available => const Icon(
        Icons.check_circle_rounded,
        color: HcColors.success,
        size: 18,
        semanticLabel: 'Username available',
      ),
      _UsernameCheck.taken => const Icon(
        Icons.cancel_rounded,
        color: HcColors.error,
        size: 18,
        semanticLabel: 'Username taken',
      ),
    };

    return HcCard(
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_formError != null) ...[
              HcInlineMessage(message: _formError!),
              const SizedBox(height: HcSpace.md),
            ],
            HcTextField(
              fieldKey: const Key('edit_name'),
              controller: _name,
              label: 'Full name',
              icon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              maxLength: Validators.nameMax,
              validator: Validators.fullName,
              enabled: !_saving,
              onFieldSubmitted: (_) => _usernameFocus.requestFocus(),
            ),
            const SizedBox(height: HcSpace.md),
            Stack(
              alignment: Alignment.topRight,
              children: [
                HcTextField(
                  fieldKey: const Key('edit_username'),
                  controller: _username,
                  focusNode: _usernameFocus,
                  label: 'Username (optional)',
                  hint: 'e.g. malak_explorer',
                  icon: Icons.alternate_email_rounded,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newUsername],
                  maxLength: Validators.usernameMax,
                  helper: 'Shown to other explorers, e.g. on leaderboards.',
                  validator: (v) {
                    final err = Validators.optionalUsername(v);
                    if (err != null) return err;
                    if (_usernameCheck == _UsernameCheck.taken) {
                      return 'That username is already taken.';
                    }
                    return null;
                  },
                  enabled: !_saving,
                  onFieldSubmitted: (_) => _save(),
                ),
                if (usernameStatus != null)
                  Positioned(right: 16, top: 18, child: usernameStatus),
              ],
            ),
            const SizedBox(height: HcSpace.md),
            // Email is owned by Supabase Auth and changes only after
            // verification, so it's read-only here and managed in Settings.
            MergeSemantics(
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                  enabled: false,
                ),
                child: Text(
                  profile.email,
                  style: HcText.bodyStrong.copyWith(color: HcColors.sand),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed:
                    () => Navigator.of(context).pushNamed(AppRoutes.settings),
                child: const Text('Change email in Settings'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.value,
    this.destructive = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? HcColors.error : HcColors.ivory;
    return ListTile(
      minTileHeight: 56,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HcRadii.field),
      ),
      leading: Icon(icon, color: destructive ? HcColors.error : HcColors.gold),
      title: Text(label, style: HcText.bodyStrong.copyWith(color: color)),
      onTap: () => Navigator.of(context).pop(value),
    );
  }
}

/// Save button that morphs into an animated check after a successful save.
class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.saving,
    required this.saved,
    required this.onPressed,
  });
  final bool saving;
  final bool saved;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: HcMotion.of(context, HcMotion.medium),
      transitionBuilder:
          (c, a) => ScaleTransition(
            scale: a,
            child: FadeTransition(opacity: a, child: c),
          ),
      child:
          saved
              ? Semantics(
                key: const ValueKey('saved'),
                liveRegion: true,
                label: 'Saved',
                child: Container(
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(HcRadii.button),
                    border: Border.all(
                      color: HcColors.success.withValues(alpha: .6),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_rounded, color: HcColors.success),
                      const SizedBox(width: 8),
                      Text(
                        'Saved',
                        style: HcText.button.copyWith(color: HcColors.success),
                      ),
                    ],
                  ),
                ),
              )
              : HcButton(
                key: const ValueKey('save'),
                label: 'Save Changes',
                loading: saving,
                onPressed: onPressed,
              ),
    );
  }
}
