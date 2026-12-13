import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/collection_controller.dart';
import '../../controllers/collection_scope.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_motion.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/hc_button.dart';
import '../../core/widgets/hc_surfaces.dart';
import '../../models/collection/collection_models.dart';
import '../../repositories/collection_repository.dart';
import '../../services/quest_photo_picker.dart';
import '../quests/widgets/quest_widgets.dart';
import 'widgets/collection_widgets.dart';
import 'widgets/photo_memory_image.dart';

/// Page 6 (Member 4): Photo Memories, the explorer's private photo journal.
///
/// Photos live in the private `photo-memories` bucket under the user's own
/// folder; Row Level Security means no one else can list, open or delete them.
class PhotoMemoriesScreen extends StatefulWidget {
  const PhotoMemoriesScreen({super.key, this.initialLocationId});

  /// Pre-selects a landmark (from Collection Details).
  final String? initialLocationId;

  @override
  State<PhotoMemoriesScreen> createState() => _PhotoMemoriesScreenState();
}

class _PhotoMemoriesScreenState extends State<PhotoMemoriesScreen> {
  String? _locationFilter;

  @override
  void initState() {
    super.initState();
    _locationFilter = widget.initialLocationId;
  }

  Future<void> _add() async {
    final c = CollectionScope.read(context);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: HcColors.plum,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(HcRadii.sheet),
        ),
      ),
      builder:
          (_) => _AddPhotoSheet(
            controller: c,
            picker: CollectionScope.pickerOf(context),
            initialLocationId: _locationFilter,
          ),
    );
    if (saved == true && mounted) {
      HcFeedback.success(context, 'Photo memory saved.');
    }
  }

  void _open(PhotoMemory photo) {
    // A lingering "saved" snackbar would cover the viewer's Delete button.
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    Navigator.of(
      context,
    ).push(HcPageRoute<void>(builder: (_) => _PhotoViewer(photoId: photo.id)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.collection;
    final all = c.photos;
    final photos =
        _locationFilter == null
            ? all
            : [
              for (final p in all)
                if (p.locationId == _locationFilter) p,
            ];

    final Widget body;
    if (!c.hasLoaded && c.isLoading) {
      body = const CollectionLoading();
    } else {
      body = RefreshIndicator(
        color: HcColors.gold,
        backgroundColor: HcColors.plum,
        onRefresh: c.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            HcSpace.lg,
            HcSpace.sm,
            HcSpace.lg,
            HcSpace.xxl,
          ),
          children: [
            Text('Photo Memories', style: HcText.title),
            const SizedBox(height: 4),
            Text(
              'Your own photos from across Historic Cairo. Only you can see '
              'them.',
              style: HcText.body,
            ),
            const SizedBox(height: HcSpace.md),
            CollectionLoadError(controller: c),
            HcButton(
              label: 'Add a Photo',
              icon: Icons.add_a_photo_outlined,
              loading: c.isBusy('photo:add'),
              onPressed: _add,
            ),
            const SizedBox(height: HcSpace.md),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _locationFilter == null,
                    onTap: () => setState(() => _locationFilter = null),
                  ),
                  for (final l in c.locations) ...[
                    const SizedBox(width: HcSpace.sm),
                    _FilterChip(
                      label: l.name,
                      selected: _locationFilter == l.id,
                      onTap: () => setState(() => _locationFilter = l.id),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: HcSpace.md),
            if (photos.isEmpty)
              CollectionEmptyState(
                icon: Icons.photo_camera_outlined,
                title:
                    _locationFilter == null
                        ? 'No memories yet'
                        : 'No photos for this landmark',
                message:
                    'Add a photo from your visit and it will be kept '
                    'here, tied to the landmark.',
                actionLabel: 'Add a Photo',
                onAction: _add,
              )
            else
              LayoutBuilder(
                builder: (context, box) {
                  final cols = box.maxWidth >= 480 ? 3 : 2;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: photos.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisSpacing: HcSpace.sm + 4,
                      crossAxisSpacing: HcSpace.sm + 4,
                      childAspectRatio: 0.82,
                    ),
                    itemBuilder:
                        (context, i) => HcEntrance(
                          index: i,
                          child: _PhotoTile(
                            photo: photos[i],
                            onTap: () => _open(photos[i]),
                          ),
                        ),
                  );
                },
              ),
          ],
        ),
      );
    }

    return QuestScaffold(
      title: 'Photo Memories',
      actions: const [CollectionHomeButton()],
      body: body,
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
    showCheckmark: false,
    selectedColor: HcColors.gold.withValues(alpha: 0.85),
    backgroundColor: HcColors.plum,
    side: const BorderSide(color: HcColors.goldBorder),
    labelStyle: HcText.label.copyWith(
      color: selected ? HcColors.plumDeep : HcColors.goldLight,
      fontWeight: FontWeight.w700,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(HcRadii.button),
    ),
  );
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.photo, required this.onTap});
  final PhotoMemory photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.collection;
    final name = c.locationById(photo.locationId)?.name ?? 'Historic Cairo';
    return Semantics(
      button: true,
      label: 'Photo at $name, ${HcDateFormat.long(photo.createdAt)}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(HcRadii.card),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              color: HcColors.plum,
              borderRadius: BorderRadius.circular(HcRadii.card),
              border: Border.all(color: HcColors.goldHairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: PhotoMemoryImage(
                      photo: photo,
                      radius: HcRadii.field - 4,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: HcText.label.copyWith(color: HcColors.ivory),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        HcDateFormat.long(photo.createdAt),
                        style: HcText.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-size photo with pinch-to-zoom, details and delete.
class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.photoId});
  final String photoId;

  Future<void> _delete(BuildContext context, PhotoMemory photo) async {
    final c = CollectionScope.read(context);
    final ok = await showHcConfirm(
      context,
      title: 'Delete this photo?',
      message: 'This memory will be removed from your collection for good.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    HapticFeedback.mediumImpact();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await c.deletePhoto(photo);
      navigator.maybePop();
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Photo deleted.')));
    } on AppException catch (e) {
      if (context.mounted) HcFeedback.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.collection;
    PhotoMemory? photo;
    for (final p in c.photos) {
      if (p.id == photoId) photo = p;
    }
    if (photo == null) {
      // Deleted (or not the user's): never show it.
      return const QuestScaffold(
        title: 'Photo',
        actions: [CollectionHomeButton()],
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(HcSpace.lg),
            child: CollectionEmptyState(
              icon: Icons.photo_outlined,
              title: 'Photo not available',
              message: 'This memory is no longer in your collection.',
            ),
          ),
        ),
      );
    }
    final location = c.locationById(photo.locationId);
    final busy = c.isBusy('photo:${photo.id}');
    return QuestScaffold(
      title: location?.name ?? 'Photo Memory',
      actions: const [CollectionHomeButton()],
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: HcSpace.md),
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: PhotoMemoryImage(
                  photo: photo,
                  fit: BoxFit.contain,
                  radius: HcRadii.card,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(HcSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  location?.name ?? 'Historic Cairo',
                  style: HcText.headline,
                ),
                const SizedBox(height: 2),
                Text(HcDateFormat.long(photo.createdAt), style: HcText.caption),
                if (photo.caption != null) ...[
                  const SizedBox(height: HcSpace.sm),
                  Text(photo.caption!, style: HcText.body),
                ],
                const SizedBox(height: HcSpace.md),
                HcButton(
                  label: 'Delete Photo',
                  icon: Icons.delete_outline_rounded,
                  variant: HcButtonVariant.danger,
                  loading: busy,
                  onPressed: () => _delete(context, photo!),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet: pick a photo, choose its landmark, add a caption, save.
class _AddPhotoSheet extends StatefulWidget {
  const _AddPhotoSheet({
    required this.controller,
    required this.picker,
    this.initialLocationId,
  });

  final CollectionController controller;
  final QuestPhotoPicker picker;
  final String? initialLocationId;

  @override
  State<_AddPhotoSheet> createState() => _AddPhotoSheetState();
}

class _AddPhotoSheetState extends State<_AddPhotoSheet> {
  final _caption = TextEditingController();
  Uint8List? _bytes;
  String? _locationId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _locationId = widget.initialLocationId;
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick(PhotoSource source) async {
    setState(() => _error = null);
    try {
      final picked = await widget.picker.pick(source);
      if (picked == null || !mounted) return; // cancelled
      PhotoMemoryValidator.validate(picked.bytes);
      setState(() => _bytes = picked.bytes);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'We couldn’t open your camera or gallery.');
      }
    }
  }

  Future<void> _save() async {
    final bytes = _bytes;
    final locationId = _locationId;
    if (bytes == null || locationId == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.addPhoto(
        locationId: locationId,
        bytes: bytes,
        caption: _caption.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locations = widget.controller.locations;
    final canSave = _bytes != null && _locationId != null && !_saving;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        HcSpace.lg,
        HcSpace.lg,
        HcSpace.lg,
        HcSpace.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New Photo Memory', style: HcText.headline),
            const SizedBox(height: HcSpace.md),
            if (_bytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(HcRadii.field),
                child: AspectRatio(
                  aspectRatio: 16 / 10,
                  child: Image.memory(
                    _bytes!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const ColoredBox(
                      color: HcColors.plumRaised,
                      child: Center(
                        child: Icon(Icons.photo_outlined,
                            color: HcColors.gold, size: 32),
                      ),
                    ),
                  ),
                ),
              ),
            if (_bytes != null) const SizedBox(height: HcSpace.sm),
            Row(
              children: [
                Expanded(
                  child: HcButton(
                    label: 'Camera',
                    icon: Icons.photo_camera_outlined,
                    variant: HcButtonVariant.outline,
                    onPressed: _saving ? null : () => _pick(PhotoSource.camera),
                  ),
                ),
                const SizedBox(width: HcSpace.sm),
                Expanded(
                  child: HcButton(
                    label: _bytes == null ? 'Gallery' : 'Change',
                    icon: Icons.photo_library_outlined,
                    variant: HcButtonVariant.outline,
                    onPressed:
                        _saving ? null : () => _pick(PhotoSource.gallery),
                  ),
                ),
              ],
            ),
            const SizedBox(height: HcSpace.md),
            Text('WHICH LANDMARK?', style: HcText.eyebrow),
            const SizedBox(height: HcSpace.sm),
            Wrap(
              spacing: HcSpace.sm,
              runSpacing: HcSpace.sm,
              children: [
                for (final l in locations)
                  ChoiceChip(
                    label: Text(l.name),
                    selected: _locationId == l.id,
                    onSelected:
                        _saving
                            ? null
                            : (_) => setState(() => _locationId = l.id),
                    showCheckmark: false,
                    selectedColor: HcColors.gold.withValues(alpha: 0.85),
                    backgroundColor: HcColors.plumRaised,
                    side: const BorderSide(color: HcColors.goldBorder),
                    labelStyle: HcText.label.copyWith(
                      color:
                          _locationId == l.id
                              ? HcColors.plumDeep
                              : HcColors.goldLight,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: HcSpace.md),
            TextFormField(
              controller: _caption,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator:
                  (v) =>
                      (v ?? '').trim().length >
                              PhotoMemoryValidator.maxCaptionLength
                          ? 'Keep the caption under '
                              '${PhotoMemoryValidator.maxCaptionLength} '
                              'characters.'
                          : null,
              enabled: !_saving,
              maxLength: PhotoMemoryValidator.maxCaptionLength,
              maxLines: 2,
              minLines: 1,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Caption (optional)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: HcSpace.sm),
              HcInlineMessage(message: _error!),
            ],
            const SizedBox(height: HcSpace.md),
            HcButton(
              label: 'Save Memory',
              loading: _saving,
              onPressed: canSave ? _save : null,
            ),
            if (_bytes == null || _locationId == null) ...[
              const SizedBox(height: HcSpace.sm),
              Text(
                _bytes == null
                    ? 'Choose a photo, then pick its landmark.'
                    : 'Pick the landmark this photo belongs to.',
                style: HcText.caption,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
