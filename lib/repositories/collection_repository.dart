import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_exception.dart';
import '../core/errors/supabase_error_mapper.dart';
import '../core/utils/image_validator.dart';
import '../models/collection/collection_models.dart';
import '../services/supabase_service.dart';

/// Data access for the explorer's collection (Member 4). Landmark *content*
/// is static (`CairoLocations`, `CairoHistory`); only per-user state lives
/// here. Every call is scoped to the signed-in user by Row Level Security.
///
/// Supabase equivalents of the REST verbs:
/// * `fetchAll`          → GET  `user_discoveries`, `saved_locations`, `photo_memories`
/// * `recordDiscoveries` → POST `user_discoveries` (ignore duplicates)
/// * `setSaved`          → POST / DELETE `saved_locations`
/// * `addPhoto`          → POST storage object + POST `photo_memories`
/// * `deletePhoto`       → DELETE `photo_memories` row + storage object
abstract interface class CollectionRepository {
  Future<CollectionSnapshot> fetchAll(String userId);

  /// Inserts discoveries that don't exist yet; existing ones are untouched.
  Future<void> recordDiscoveries(String userId, List<UserDiscovery> items);

  Future<void> setSaved(
    String userId,
    String locationId, {
    required bool saved,
  });

  Future<PhotoMemory> addPhoto(
    String userId, {
    required String locationId,
    required Uint8List bytes,
    String? caption,
  });

  Future<void> deletePhoto(String userId, PhotoMemory photo);

  /// Short-lived URLs for private photos, keyed by storage path. Paths that
  /// can't be signed are simply missing from the result.
  Future<Map<String, String>> signedUrls(List<String> paths);
}

/// Validates memory photos by content (magic bytes), like avatars.
abstract final class PhotoMemoryValidator {
  /// Keep in sync with `file_size_limit` on the `photo-memories` bucket.
  static const int maxBytes = 5 * 1024 * 1024;
  static const int maxCaptionLength = 200;

  static AvatarImageType validate(Uint8List bytes) {
    if (bytes.length > maxBytes) {
      throw CollectionFailure(CollectionFailureKind.imageTooLarge);
    }
    final type =
        bytes.length < AvatarImageValidator.minBytes
            ? null
            : AvatarImageValidator.sniff(bytes);
    if (type == null) {
      throw CollectionFailure(CollectionFailureKind.invalidImage);
    }
    return type;
  }
}

/// Supabase implementation (see
/// `supabase/migrations/20261213120000_member4_collection.sql`).
class SupabaseCollectionRepository implements CollectionRepository {
  SupabaseCollectionRepository({SupabaseClient? client})
    : _clientOverride = client;

  static const String photosBucket = 'photo-memories';
  static const int signedUrlTtlSeconds = 3600;

  final SupabaseClient? _clientOverride;
  SupabaseClient get _db => _clientOverride ?? SupabaseService.instance.client;

  /// Reuse signed URLs while they are still valid.
  final Map<String, (String url, DateTime expires)> _urlCache = {};

  Future<T> _guard<T>(
    Future<T> Function() body, {
    CollectionFailureKind fallback = CollectionFailureKind.unknown,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    try {
      return await body().timeout(timeout);
    } on CollectionFailure {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('[collection] $e');
      // Tables, bucket or columns missing: the migration wasn't applied.
      if (e is PostgrestException &&
          (e.code == 'PGRST205' ||
              e.code == '42P01' ||
              e.code == '42703' ||
              e.code == 'PGRST204' ||
              e.code == '42501')) {
        throw CollectionFailure(
          CollectionFailureKind.setupMissing,
          debugCode: e.code,
          cause: e,
        );
      }
      if (e is StorageException && e.statusCode == '404') {
        throw CollectionFailure(
          CollectionFailureKind.setupMissing,
          debugCode: 'bucket',
          cause: e,
        );
      }
      final mapped = SupabaseErrorMapper.map(e);
      final kind = switch (mapped.kind) {
        AuthFailureKind.network => CollectionFailureKind.network,
        AuthFailureKind.sessionExpired => CollectionFailureKind.unauthenticated,
        _ => fallback,
      };
      throw CollectionFailure(kind, debugCode: mapped.debugCode, cause: e);
    }
  }

  @override
  Future<CollectionSnapshot> fetchAll(String userId) => _guard(() async {
    final results = await Future.wait([
      _db
          .from('user_discoveries')
          .select('location_id, quest_id, source, discovered_at')
          .eq('user_id', userId),
      _db
          .from('saved_locations')
          .select('location_id, saved_at')
          .eq('user_id', userId),
      _db
          .from('photo_memories')
          .select('id, user_id, location_id, storage_path, caption, created_at')
          .eq('user_id', userId)
          .order('created_at', ascending: false),
    ]);
    return CollectionSnapshot(
      discoveries: [
        for (final r in results[0])
          UserDiscovery.fromRow(Map<String, dynamic>.from(r)),
      ],
      saved: [
        for (final r in results[1])
          SavedLocation.fromRow(Map<String, dynamic>.from(r)),
      ],
      photos: [
        for (final r in results[2])
          PhotoMemory.fromRow(Map<String, dynamic>.from(r)),
      ],
    );
  });

  @override
  Future<void> recordDiscoveries(String userId, List<UserDiscovery> items) {
    if (items.isEmpty) return Future.value();
    return _guard(() async {
      await _db
          .from('user_discoveries')
          .upsert(
            [
              for (final d in items)
                {
                  'user_id': userId,
                  'location_id': d.locationId,
                  if (d.questId != null) 'quest_id': d.questId,
                  'source': d.source.dbValue,
                  'discovered_at': d.discoveredAt.toUtc().toIso8601String(),
                },
            ],
            onConflict: 'user_id,location_id',
            ignoreDuplicates: true,
          );
    });
  }

  @override
  Future<void> setSaved(
    String userId,
    String locationId, {
    required bool saved,
  }) => _guard(() async {
    if (saved) {
      await _db
          .from('saved_locations')
          .upsert(
            {'user_id': userId, 'location_id': locationId},
            onConflict: 'user_id,location_id',
            ignoreDuplicates: true,
          );
    } else {
      await _db
          .from('saved_locations')
          .delete()
          .eq('user_id', userId)
          .eq('location_id', locationId);
    }
  });

  @override
  Future<PhotoMemory> addPhoto(
    String userId, {
    required String locationId,
    required Uint8List bytes,
    String? caption,
  }) {
    final type = PhotoMemoryValidator.validate(bytes);
    final trimmed = caption?.trim();
    final cleanCaption =
        (trimmed == null || trimmed.isEmpty)
            ? null
            : trimmed.substring(
              0,
              trimmed.length > PhotoMemoryValidator.maxCaptionLength
                  ? PhotoMemoryValidator.maxCaptionLength
                  : trimmed.length,
            );
    final path =
        '$userId/$locationId-${DateTime.now().millisecondsSinceEpoch}.${type.extension}';
    return _guard(
      () async {
        await _db.storage
            .from(photosBucket)
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(
                contentType: type.mimeType,
                upsert: false,
                cacheControl: '3600',
              ),
            );
        try {
          final row =
              await _db
                  .from('photo_memories')
                  .insert({
                    'user_id': userId,
                    'location_id': locationId,
                    'storage_path': path,
                    if (cleanCaption != null) 'caption': cleanCaption,
                  })
                  .select(
                    'id, user_id, location_id, storage_path, caption, created_at',
                  )
                  .single();
          return PhotoMemory.fromRow(Map<String, dynamic>.from(row));
        } catch (_) {
          // Don't leave an orphaned upload behind if the row failed.
          try {
            await _db.storage.from(photosBucket).remove([path]);
          } catch (_) {}
          rethrow;
        }
      },
      fallback: CollectionFailureKind.uploadFailed,
      timeout: const Duration(seconds: 60),
    );
  }

  @override
  Future<void> deletePhoto(String userId, PhotoMemory photo) =>
      _guard(() async {
        // Row first (RLS makes this a no-op for other users' rows), then the
        // file, so a failure never leaves a row pointing at a missing file.
        await _db
            .from('photo_memories')
            .delete()
            .eq('id', photo.id)
            .eq('user_id', userId);
        _urlCache.remove(photo.storagePath);
        try {
          await _db.storage.from(photosBucket).remove([photo.storagePath]);
        } catch (_) {
          // Row is gone; an orphaned file is invisible and owner-only.
        }
      });

  @override
  Future<Map<String, String>> signedUrls(List<String> paths) async {
    final now = DateTime.now();
    final out = <String, String>{};
    final missing = <String>[];
    for (final p in paths) {
      final cached = _urlCache[p];
      if (cached != null && cached.$2.isAfter(now)) {
        out[p] = cached.$1;
      } else {
        missing.add(p);
      }
    }
    if (missing.isEmpty) return out;
    try {
      final signed = await _db.storage
          .from(photosBucket)
          .createSignedUrlsResult(missing, signedUrlTtlSeconds);
      final expires =
          now.add(const Duration(seconds: signedUrlTtlSeconds - 120));
      for (final s in signed) {
        if (s is SignedUrlSuccess && s.signedUrl.isNotEmpty) {
          out[s.path] = s.signedUrl;
          _urlCache[s.path] = (s.signedUrl, expires);
        }
      }
    } catch (e) {
      // A missing photo should never break the screen.
      SupabaseErrorMapper.map(e);
    }
    return out;
  }
}

/// In-memory implementation for tests and previews. Behaves like the
/// Supabase one: scoped per user, ignores duplicate discoveries.
class InMemoryCollectionRepository implements CollectionRepository {
  final Map<String, Map<String, UserDiscovery>> discoveries = {};
  final Map<String, Map<String, SavedLocation>> saved = {};
  final Map<String, List<PhotoMemory>> photos = {};
  final Map<String, Uint8List> files = {};

  /// Set to make the next call throw (then clears itself).
  CollectionFailure? failNext;
  int _seq = 0;

  void _maybeFail() {
    final f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  @override
  Future<CollectionSnapshot> fetchAll(String userId) async {
    _maybeFail();
    return CollectionSnapshot(
      discoveries: List.of(discoveries[userId]?.values ?? const []),
      saved: List.of(saved[userId]?.values ?? const []),
      photos: List.of(photos[userId] ?? const []),
    );
  }

  @override
  Future<void> recordDiscoveries(String userId, List<UserDiscovery> items) async {
    _maybeFail();
    final mine = discoveries.putIfAbsent(userId, () => {});
    for (final d in items) {
      mine.putIfAbsent(d.locationId, () => d);
    }
  }

  @override
  Future<void> setSaved(
    String userId,
    String locationId, {
    required bool saved,
  }) async {
    _maybeFail();
    final mine = this.saved.putIfAbsent(userId, () => {});
    if (saved) {
      mine.putIfAbsent(
        locationId,
        () => SavedLocation(locationId: locationId, savedAt: DateTime.now()),
      );
    } else {
      mine.remove(locationId);
    }
  }

  @override
  Future<PhotoMemory> addPhoto(
    String userId, {
    required String locationId,
    required Uint8List bytes,
    String? caption,
  }) async {
    final type = PhotoMemoryValidator.validate(bytes);
    _maybeFail();
    final n = ++_seq;
    final path = '$userId/$locationId-$n.${type.extension}';
    files[path] = bytes;
    final photo = PhotoMemory(
      id: 'photo-$n',
      userId: userId,
      locationId: locationId,
      storagePath: path,
      createdAt: DateTime.now(),
      caption: caption?.trim().isEmpty ?? true ? null : caption!.trim(),
    );
    photos.putIfAbsent(userId, () => []).insert(0, photo);
    return photo;
  }

  @override
  Future<void> deletePhoto(String userId, PhotoMemory photo) async {
    _maybeFail();
    // Like RLS: only the owner's rows can be removed.
    photos[userId]?.removeWhere((p) => p.id == photo.id);
    files.remove(photo.storagePath);
  }

  @override
  Future<Map<String, String>> signedUrls(List<String> paths) async => {
        for (final p in paths)
          if (files.containsKey(p)) p: 'https://example.test/$p',
      };
}
