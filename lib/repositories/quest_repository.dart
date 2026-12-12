import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_exception.dart';
import '../core/errors/supabase_error_mapper.dart';
import '../core/utils/image_validator.dart';
import '../models/quests/quest_progress.dart';
import '../services/supabase_service.dart';

/// Data access for an explorer's quest progress and photo submissions
/// (Member 3). Quest *content* is static (`CairoQuests`); only per-user state
/// lives here.
///
/// Supabase equivalents of the REST verbs:
/// * `fetchProgress`  → GET    `quest_progress?user_id=eq.<uid>`
/// * `saveProgress`   → POST/PATCH (upsert) `quest_progress`
/// * `submitPhoto`    → POST   storage object + POST `quest_photo_submissions`
abstract interface class QuestRepository {
  Future<List<QuestProgress>> fetchProgress(String userId);

  Future<void> saveProgress(String userId, QuestProgress progress);

  /// Stores [bytes] for review and returns the storage path.
  Future<String> submitPhoto(
    String userId, {
    required String questId,
    required String stepId,
    required Uint8List bytes,
  });
}

/// Validates quest photos by content (magic bytes), like avatars.
abstract final class QuestPhotoValidator {
  /// Keep in sync with `file_size_limit` on the `quest-photos` bucket.
  static const int maxBytes = 5 * 1024 * 1024;

  static AvatarImageType validate(Uint8List bytes) {
    if (bytes.length > maxBytes) {
      throw QuestFailure(QuestFailureKind.imageTooLarge);
    }
    final type =
        bytes.length < AvatarImageValidator.minBytes
            ? null
            : AvatarImageValidator.sniff(bytes);
    if (type == null) throw QuestFailure(QuestFailureKind.invalidImage);
    return type;
  }
}

/// Supabase implementation: `public.quest_progress`,
/// `public.quest_photo_submissions` and the private `quest-photos` bucket
/// (see `supabase/migrations/20261212120000_member3_quests.sql`).
class SupabaseQuestRepository implements QuestRepository {
  SupabaseQuestRepository({SupabaseClient? client}) : _clientOverride = client;

  static const String photosBucket = 'quest-photos';

  final SupabaseClient? _clientOverride;
  SupabaseClient get _db => _clientOverride ?? SupabaseService.instance.client;

  Future<T> _guard<T>(
    Future<T> Function() body, {
    QuestFailureKind fallback = QuestFailureKind.unknown,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    try {
      return await body().timeout(timeout);
    } on QuestFailure {
      rethrow;
    } catch (e) {
      final mapped = SupabaseErrorMapper.map(e);
      final kind = switch (mapped.kind) {
        AuthFailureKind.network => QuestFailureKind.network,
        AuthFailureKind.sessionExpired => QuestFailureKind.unauthenticated,
        _ => fallback,
      };
      throw QuestFailure(kind, debugCode: mapped.debugCode, cause: e);
    }
  }

  @override
  Future<List<QuestProgress>> fetchProgress(String userId) => _guard(() async {
    final rows = await _db
        .from('quest_progress')
        .select(
          'quest_id, status, current_step, step_results, xp_granted, '
          'started_at, completed_at',
        )
        .eq('user_id', userId);
    return [
      for (final r in rows) QuestProgress.fromRow(Map<String, dynamic>.from(r)),
    ];
  });

  @override
  Future<void> saveProgress(String userId, QuestProgress progress) =>
      _guard(() async {
        await _db.from('quest_progress').upsert({
          'user_id': userId,
          ...progress.toRow(),
        }, onConflict: 'user_id,quest_id');
      });

  @override
  Future<String> submitPhoto(
    String userId, {
    required String questId,
    required String stepId,
    required Uint8List bytes,
  }) {
    final type = QuestPhotoValidator.validate(bytes);
    final path =
        '$userId/$questId/$stepId-'
        '${DateTime.now().millisecondsSinceEpoch}.${type.extension}';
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
          await _db.from('quest_photo_submissions').insert({
            'quest_id': questId,
            'step_id': stepId,
            'storage_path': path,
          });
        } on PostgrestException catch (e) {
          // 23505: this step already has a submission. Keep the first one
          // and remove the duplicate upload.
          if (e.code != '23505') rethrow;
          await _db.storage.from(photosBucket).remove([path]);
          final existing =
              await _db
                  .from('quest_photo_submissions')
                  .select('storage_path')
                  .eq('user_id', userId)
                  .eq('quest_id', questId)
                  .eq('step_id', stepId)
                  .maybeSingle();
          return (existing?['storage_path'] as String?) ?? path;
        }
        return path;
      },
      fallback: QuestFailureKind.uploadFailed,
      timeout: const Duration(seconds: 60),
    );
  }
}

/// In-memory implementation for tests and offline development. Nothing is
/// persisted between app launches.
class InMemoryQuestRepository implements QuestRepository {
  final Map<String, Map<String, QuestProgress>> _byUser = {};

  /// Every photo "uploaded", keyed by path (lets tests assert uploads).
  final Map<String, Uint8List> photos = {};

  int saveCalls = 0;

  /// Next call throws this, then it resets.
  QuestFailure? failNext;

  void _maybeFail() {
    final f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  @override
  Future<List<QuestProgress>> fetchProgress(String userId) async {
    _maybeFail();
    return List.of(_byUser[userId]?.values ?? const <QuestProgress>[]);
  }

  @override
  Future<void> saveProgress(String userId, QuestProgress progress) async {
    _maybeFail();
    saveCalls++;
    (_byUser[userId] ??= {})[progress.questId] = progress;
  }

  @override
  Future<String> submitPhoto(
    String userId, {
    required String questId,
    required String stepId,
    required Uint8List bytes,
  }) async {
    _maybeFail();
    final type = QuestPhotoValidator.validate(bytes);
    final path = '$userId/$questId/$stepId-${photos.length}.${type.extension}';
    photos[path] = bytes;
    return path;
  }
}
