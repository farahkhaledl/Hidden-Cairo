import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/quest_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/quests/quest.dart';
import '../../repositories/quest_repository.dart';
import '../../services/quest_photo_picker.dart';
import 'quest_navigation.dart';
import 'widgets/quest_widgets.dart';

/// Page 5 (Member 3): Photo Challenge.
///
/// Capture with the camera or choose from the gallery, preview, retake and
/// submit. A submission is stored for review and marked "pending review";
/// the app never claims it was verified automatically.
class PhotoChallengeScreen extends StatefulWidget {
  const PhotoChallengeScreen({super.key, required this.questId});
  final String questId;

  @override
  State<PhotoChallengeScreen> createState() => _PhotoChallengeScreenState();
}

class _PhotoChallengeScreenState extends State<PhotoChallengeScreen> {
  bool _picking = false;
  String? _pickError;

  // Optional field note (lab: Form + validator). Never a graded answer.
  final _noteFormKey = GlobalKey<FormState>();
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  static String? validateNote(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null; // optional
    if (v.length > 80) return 'Keep your note under 80 characters.';
    if (RegExp(r'(https?://|www\.)', caseSensitive: false).hasMatch(v)) {
      return 'Links aren’t allowed in field notes.';
    }
    return null;
  }

  Future<void> _pick(QuestStep step, PhotoSource source) async {
    if (_picking) return;
    final c = QuestScope.read(context);
    final picker = QuestScope.pickerOf(context);
    setState(() {
      _picking = true;
      _pickError = null;
    });
    try {
      final photo = await picker.pick(source);
      if (!mounted) return;
      if (photo == null) {
        // Cancelled: keep any earlier photo exactly as it was.
        return;
      }
      // Same content checks the upload uses, before showing a preview.
      QuestPhotoValidator.validate(photo.bytes);
      c.setPhotoDraft(widget.questId, step.id, photo);
    } on PlatformException catch (e) {
      if (!mounted) return;
      final denied = e.code.contains('denied') || e.code.contains('access');
      setState(
        () =>
            _pickError =
                denied
                    ? (source == PhotoSource.camera
                        ? 'Camera access is off. Allow it in your phone’s Settings, or '
                            'choose a photo from your gallery.'
                        : 'Photo library access is off. Allow it in your phone’s '
                            'Settings to choose a photo.')
                    : 'We couldn’t open the ${source == PhotoSource.camera ? 'camera' : 'gallery'}. '
                        'Please try again.',
      );
    } on AppException catch (e) {
      if (mounted) setState(() => _pickError = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _pickError =
                  source == PhotoSource.camera
                      ? 'The camera isn’t available here. Choose a photo from your '
                          'gallery instead.'
                      : 'We couldn’t open the gallery. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit(QuestStep step) async {
    final c = QuestScope.read(context);
    final draft = c.photoDraft(widget.questId, step.id);
    if (draft == null) {
      HcFeedback.show(context, 'Take or choose a photo first.');
      return;
    }
    if (!(_noteFormKey.currentState?.validate() ?? true)) return;
    final confirmed = await showHcConfirm(
      context,
      title: 'Submit this photo?',
      message:
          'It will be saved to your quest and reviewed by the Hidden '
          'Cairo team. You can’t replace it after submitting.',
      confirmLabel: 'Submit',
    );
    if (!confirmed || !mounted) return;
    try {
      await c.submitPhoto(
        widget.questId,
        step.id,
        draft.bytes,
        note: _note.text,
      );
      if (!mounted) return;
      await QuestNav.replaceWithCurrent(context, c, widget.questId);
    } on AppException catch (e) {
      if (mounted) HcFeedback.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.quests;
    final quest = c.questById(widget.questId);
    final progress = c.progressFor(widget.questId);
    final step = c.currentStep(widget.questId);
    final challenge = step?.challenge;
    if (quest == null ||
        progress == null ||
        step == null ||
        challenge is! PhotoChallenge) {
      return const QuestMissingView(
        message:
            'This photo challenge isn’t available. Return to the quest '
            'details.',
      );
    }
    final result = progress.resultFor(step.id);
    final submitted = result.outcome.isDone;
    final draft = c.photoDraft(quest.id, step.id);
    final submitting = c.isBusy('photo:${quest.id}/${step.id}');
    final image = quest.location?.image;
    final stepNo = progress.currentStepIndex + 1;

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded, color: HcColors.ivory),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text('Step $stepNo of ${quest.steps.length}'),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Viewfinder: the picked photo, or the landmark dimmed as a guide.
          if (draft != null)
            Image.memory(
              draft.bytes,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder:
                  (_, __, ___) => const ColoredBox(
                    color: HcColors.night,
                    child: Center(
                      child: Text(
                        'Preview unavailable for this photo',
                        style: TextStyle(color: HcColors.sand),
                      ),
                    ),
                  ),
            )
          else if (image != null)
            Opacity(
              opacity: 0.45,
              child: Image.asset(
                image,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
              ),
            )
          else
            const ColoredBox(color: HcColors.night),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xCC16101A),
                    Colors.transparent,
                    Color(0xEE16101A),
                  ],
                  stops: [0, .45, 1],
                ),
              ),
            ),
          ),
          if (draft == null && !submitted)
            const IgnorePointer(child: _ViewfinderBrackets()),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: HcSpace.sm),
                _InstructionPill(text: challenge.lookFor),
                const SizedBox(height: HcSpace.sm),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: HcSpace.lg),
                  child: Text(
                    challenge.instruction,
                    style: HcText.bodyStrong,
                    textAlign: TextAlign.center,
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    HcSpace.lg,
                    0,
                    HcSpace.lg,
                    HcSpace.lg,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: AnimatedSwitcher(
                      duration: HcMotion.of(context, HcMotion.medium),
                      child:
                          submitted
                              ? _SubmittedPanel(
                                key: const ValueKey('submitted'),
                                onContinue:
                                    () => QuestNav.replaceWithCurrent(
                                      context,
                                      c,
                                      quest.id,
                                    ),
                              )
                              : draft == null
                              ? _CaptureControls(
                                key: const ValueKey('capture'),
                                busy: _picking,
                                error: _pickError,
                                onCamera: () => _pick(step, PhotoSource.camera),
                                onGallery:
                                    () => _pick(step, PhotoSource.gallery),
                              )
                              : _PreviewControls(
                                key: const ValueKey('preview'),
                                noteForm: Form(
                                  key: _noteFormKey,
                                  child: TextFormField(
                                    controller: _note,
                                    validator: validateNote,
                                    maxLength: 80,
                                    textInputAction: TextInputAction.done,
                                    decoration: const InputDecoration(
                                      labelText: 'Field note (optional)',
                                      hintText: 'What caught your eye?',
                                      prefixIcon: Icon(Icons.edit_note_rounded),
                                      counterText: '',
                                    ),
                                  ),
                                ),
                                busy: submitting,
                                error: _pickError,
                                onRetake: () => _pick(step, PhotoSource.camera),
                                onChooseAnother:
                                    () => _pick(step, PhotoSource.gallery),
                                onSubmit: () => _submit(step),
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

class _InstructionPill extends StatelessWidget {
  const _InstructionPill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
    decoration: BoxDecoration(
      color: HcColors.plumDeep.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(HcRadii.button),
      border: Border.all(color: HcColors.goldBorder),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.center_focus_strong_rounded,
          size: 18,
          color: HcColors.goldLight,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: HcText.label.copyWith(color: HcColors.ivory),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}

class _ViewfinderBrackets extends StatelessWidget {
  const _ViewfinderBrackets();

  @override
  Widget build(BuildContext context) => Center(
    child: FractionallySizedBox(
      widthFactor: 0.72,
      heightFactor: 0.42,
      child: CustomPaint(painter: _BracketPainter()),
    ),
  );
}

class _BracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p =
        Paint()
          ..color = HcColors.goldLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round;
    const l = 28.0;
    final w = size.width, h = size.height;
    for (final (x, y, dx, dy) in [
      (0.0, 0.0, 1.0, 1.0),
      (w, 0.0, -1.0, 1.0),
      (0.0, h, 1.0, -1.0),
      (w, h, -1.0, -1.0),
    ]) {
      canvas.drawLine(Offset(x, y), Offset(x + l * dx, y), p);
      canvas.drawLine(Offset(x, y), Offset(x, y + l * dy), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CaptureControls extends StatelessWidget {
  const _CaptureControls({
    super.key,
    required this.busy,
    required this.error,
    required this.onCamera,
    required this.onGallery,
  });

  final bool busy;
  final String? error;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (error != null) ...[
        HcInlineMessage(message: error!),
        const SizedBox(height: HcSpace.md),
      ],
      Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _RoundIconButton(
                icon: Icons.photo_library_outlined,
                tooltip: 'Choose from gallery',
                onPressed: busy ? null : onGallery,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Take photo',
            child: GestureDetector(
              onTap:
                  busy
                      ? null
                      : () {
                        HapticFeedback.mediumImpact();
                        onCamera();
                      },
              child: Container(
                width: 78,
                height: 78,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: HcColors.goldLight, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: HcColors.gold.withValues(alpha: 0.35),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: HcColors.ivory,
                  ),
                  child:
                      busy
                          ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: HcColors.bronze,
                            ),
                          )
                          : null,
                ),
              ),
            ),
          ),
          const Expanded(child: SizedBox()),
        ],
      ),
      const SizedBox(height: HcSpace.sm),
      Text(
        'Tap to capture · or choose from your gallery',
        style: HcText.caption.copyWith(color: HcColors.sand),
      ),
    ],
  );
}

class _PreviewControls extends StatelessWidget {
  const _PreviewControls({
    super.key,
    required this.noteForm,
    required this.busy,
    required this.error,
    required this.onRetake,
    required this.onChooseAnother,
    required this.onSubmit,
  });

  final Widget noteForm;
  final bool busy;
  final String? error;
  final VoidCallback onRetake;
  final VoidCallback onChooseAnother;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      noteForm,
      const SizedBox(height: HcSpace.sm),
      if (error != null) ...[
        HcInlineMessage(message: error!),
        const SizedBox(height: HcSpace.md),
      ],
      Row(
        children: [
          Expanded(
            child: HcButton(
              label: 'Retake',
              icon: Icons.photo_camera_outlined,
              variant: HcButtonVariant.outline,
              onPressed: busy ? null : onRetake,
            ),
          ),
          const SizedBox(width: HcSpace.sm),
          Expanded(
            child: HcButton(
              label: 'Gallery',
              icon: Icons.photo_library_outlined,
              variant: HcButtonVariant.outline,
              onPressed: busy ? null : onChooseAnother,
            ),
          ),
        ],
      ),
      const SizedBox(height: HcSpace.sm),
      HcButton(
        label: 'Submit Photo',
        icon: Icons.cloud_upload_outlined,
        loading: busy,
        onPressed: onSubmit,
      ),
    ],
  );
}

class _SubmittedPanel extends StatelessWidget {
  const _SubmittedPanel({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => HcCard(
    translucent: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.schedule_rounded, color: HcColors.warning, size: 34),
        const SizedBox(height: HcSpace.sm),
        Text('Submitted · pending review', style: HcText.headline),
        const SizedBox(height: 4),
        Text(
          'Your photo is saved and counts toward this quest now. It hasn’t '
          'been checked automatically; the Hidden Cairo team reviews it later.',
          style: HcText.body,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: HcSpace.md),
        HcButton(label: 'Continue', trailingArrow: true, onPressed: onContinue),
      ],
    ),
  );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: HcColors.plumDeep.withValues(alpha: 0.8),
    shape: const CircleBorder(side: BorderSide(color: HcColors.goldBorder)),
    child: IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, color: HcColors.goldLight),
      iconSize: 26,
      padding: const EdgeInsets.all(12),
    ),
  );
}
