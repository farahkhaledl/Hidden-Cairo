import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'image_picker_service.dart' show PhotoSource;

export 'image_picker_service.dart' show PhotoSource;

/// A photo the explorer picked for a quest challenge.
class PickedQuestPhoto {
  const PickedQuestPhoto({required this.bytes, required this.name});
  final Uint8List bytes;
  final String name;
}

/// Camera / gallery access for photo challenges (Member 3).
///
/// Separate from Member 1's avatar picker because quest photos use the rear
/// camera and a larger size. `null` always means the explorer cancelled.
abstract interface class QuestPhotoPicker {
  Future<PickedQuestPhoto?> pick(PhotoSource source);
}

class DeviceQuestPhotoPicker implements QuestPhotoPicker {
  DeviceQuestPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<PickedQuestPhoto?> pick(PhotoSource source) async {
    final XFile? file = await _picker.pickImage(
      source:
          source == PhotoSource.camera
              ? ImageSource.camera
              : ImageSource.gallery,
      preferredCameraDevice: CameraDevice.rear,
      // Downscale + recompress on device so uploads stay well under 5 MB.
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
      requestFullMetadata: false, // no EXIF/GPS in uploaded photos
    );
    if (file == null) return null; // cancelled
    return PickedQuestPhoto(bytes: await file.readAsBytes(), name: file.name);
  }
}
