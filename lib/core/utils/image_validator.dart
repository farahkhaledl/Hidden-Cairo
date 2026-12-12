import 'dart:typed_data';

import '../errors/app_exception.dart';

enum AvatarImageType {
  jpeg('image/jpeg', 'jpg'),
  png('image/png', 'png'),
  webp('image/webp', 'webp');

  const AvatarImageType(this.mimeType, this.extension);
  final String mimeType;
  final String extension;
}

/// Validates profile-photo bytes by their *content* (magic numbers), not by
/// the file name or the picker's reported MIME type, both of which a user
/// can control. The `avatars` bucket enforces the same size and MIME limits
/// server-side.
abstract final class AvatarImageValidator {
  /// Keep in sync with `file_size_limit` on the `avatars` bucket.
  static const int maxBytes = 2 * 1024 * 1024;
  static const int minBytes = 64;

  static AvatarImageType? sniff(Uint8List b) {
    if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
      return AvatarImageType.jpeg;
    }
    if (b.length >= 8 &&
        b[0] == 0x89 &&
        b[1] == 0x50 &&
        b[2] == 0x4E &&
        b[3] == 0x47 &&
        b[4] == 0x0D &&
        b[5] == 0x0A &&
        b[6] == 0x1A &&
        b[7] == 0x0A) {
      return AvatarImageType.png;
    }
    if (b.length >= 12 &&
        b[0] == 0x52 &&
        b[1] == 0x49 &&
        b[2] == 0x46 &&
        b[3] == 0x46 && // RIFF
        b[8] == 0x57 &&
        b[9] == 0x45 &&
        b[10] == 0x42 &&
        b[11] == 0x50) {
      // WEBP
      return AvatarImageType.webp;
    }
    return null;
  }

  /// Returns the detected type or throws an [AuthFailure].
  static AvatarImageType validate(Uint8List bytes) {
    if (bytes.length > maxBytes) {
      throw AuthFailure(AuthFailureKind.imageTooLarge);
    }
    final type = bytes.length < minBytes ? null : sniff(bytes);
    if (type == null) throw AuthFailure(AuthFailureKind.invalidImage);
    return type;
  }
}
