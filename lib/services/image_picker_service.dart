import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

/// Wraps image_picker so screens stay testable (fake it in widget tests).
abstract interface class ImagePickerService {
  /// Returns the picked image bytes, already downscaled, or null if the
  /// user cancelled.
  Future<Uint8List?> pick(PhotoSource source);
}

class DeviceImagePickerService implements ImagePickerService {
  DeviceImagePickerService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    final file = await _picker.pickImage(
      source:
          source == PhotoSource.camera
              ? ImageSource.camera
              : ImageSource.gallery,
      preferredCameraDevice: CameraDevice.front,
      // Downscale + recompress on device: avatars never need more than
      // 1024 px, and this keeps uploads small (and under the 2 MB limit).
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
      requestFullMetadata: false, // no EXIF/GPS: avoid leaking location
    );
    return file?.readAsBytes();
  }
}
