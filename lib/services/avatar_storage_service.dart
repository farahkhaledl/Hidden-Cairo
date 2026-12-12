import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/auth_config.dart';
import '../core/errors/supabase_error_mapper.dart';
import '../core/utils/image_validator.dart';
import 'supabase_service.dart';

/// Profile-photo storage in the private `avatars` bucket.
///
/// Layout: `<auth.uid()>/<epoch-ms>.<ext>`. Storage policies only allow a
/// user to write inside the folder named after their own id, so one user
/// can never overwrite another's photo. Each upload gets a new file name
/// (no upsert), which also busts image caches.
abstract interface class AvatarStorageService {
  Future<String> upload(String userId, Uint8List bytes, AvatarImageType type);
  Future<String?> signedUrl(String path);
  Future<void> remove(List<String> paths);
  Future<List<String>> listOwn(String userId);
}

class SupabaseAvatarStorageService implements AvatarStorageService {
  SupabaseAvatarStorageService({SupabaseClient? client})
    : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  StorageFileApi get _bucket =>
      (_clientOverride ?? SupabaseService.instance.client).storage.from(
        AuthConfig.avatarsBucket,
      );

  /// Small in-memory cache so the same signed URL is reused while valid.
  final Map<String, (String url, DateTime expires)> _urlCache = {};

  @override
  Future<String> upload(
    String userId,
    Uint8List bytes,
    AvatarImageType type,
  ) async {
    // Re-validate at the service boundary (defence in depth).
    AvatarImageValidator.validate(bytes);
    final path =
        '$userId/${DateTime.now().millisecondsSinceEpoch}.${type.extension}';
    try {
      await _bucket
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: type.mimeType,
              upsert: false,
              cacheControl: '3600',
            ),
          )
          .timeout(const Duration(seconds: 60));
      return path;
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<String?> signedUrl(String path) async {
    final cached = _urlCache[path];
    if (cached != null && cached.$2.isAfter(DateTime.now())) return cached.$1;
    try {
      final url = await _bucket.createSignedUrl(
        path,
        AuthConfig.signedUrlTtlSeconds,
      );
      _urlCache[path] = (
        url,
        DateTime.now().add(
          const Duration(seconds: AuthConfig.signedUrlTtlSeconds - 120),
        ),
      );
      return url;
    } catch (e) {
      // A missing photo should never break the profile screen.
      SupabaseErrorMapper.map(e);
      return null;
    }
  }

  @override
  Future<void> remove(List<String> paths) async {
    if (paths.isEmpty) return;
    paths.forEach(_urlCache.remove);
    try {
      await _bucket.remove(paths);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<List<String>> listOwn(String userId) async {
    try {
      final files = await _bucket.list(path: userId);
      return [for (final f in files) '$userId/${f.name}'];
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }
}
