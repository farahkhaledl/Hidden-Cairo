/// How a landmark became part of the explorer's collection.
enum DiscoverySource {
  /// Finished a Member 3 quest at the landmark.
  quest('quest'),

  /// Checked in through Member 5's landmark challenge.
  checkIn('check_in');

  const DiscoverySource(this.dbValue);
  final String dbValue;

  static DiscoverySource fromDb(Object? v) => DiscoverySource.values.firstWhere(
    (s) => s.dbValue == v,
    orElse: () => DiscoverySource.quest,
  );
}

/// One row of `public.user_discoveries`: a landmark the explorer discovered.
class UserDiscovery {
  const UserDiscovery({
    required this.locationId,
    required this.discoveredAt,
    this.questId,
    this.source = DiscoverySource.quest,
  });

  final String locationId;
  final DateTime discoveredAt;

  /// The completed Member 3 quest that unlocked this landmark, if any.
  final String? questId;
  final DiscoverySource source;

  factory UserDiscovery.fromMap(Map<String, dynamic> r) => UserDiscovery(
    locationId: r['location_id'] as String,
    discoveredAt:
        DateTime.tryParse(r['discovered_at'] as String? ?? '')?.toLocal() ??
        DateTime.now(),
    questId: r['quest_id'] as String?,
    source: DiscoverySource.fromDb(r['source']),
  );

  /// The row to save in `public.user_discoveries` for [userId].
  Map<String, dynamic> toMap(String userId) => {
    'user_id': userId,
    'location_id': locationId,
    if (questId != null) 'quest_id': questId,
    'source': source.dbValue,
    'discovered_at': discoveredAt.toUtc().toIso8601String(),
  };
}

/// One row of `public.saved_locations`.
class SavedLocation {
  const SavedLocation({required this.locationId, required this.savedAt});

  final String locationId;
  final DateTime savedAt;

  factory SavedLocation.fromMap(Map<String, dynamic> r) => SavedLocation(
    locationId: r['location_id'] as String,
    savedAt:
        DateTime.tryParse(r['saved_at'] as String? ?? '')?.toLocal() ??
        DateTime.now(),
  );
}

/// One row of `public.photo_memories`.
class PhotoMemory {
  const PhotoMemory({
    required this.id,
    required this.userId,
    required this.locationId,
    required this.storagePath,
    required this.createdAt,
    this.caption,
  });

  final String id;
  final String userId;
  final String locationId;

  /// Path inside the private `photo-memories` bucket (`<uid>/<file>`).
  final String storagePath;
  final DateTime createdAt;
  final String? caption;

  factory PhotoMemory.fromMap(Map<String, dynamic> r) => PhotoMemory(
    id: r['id'] as String,
    userId: r['user_id'] as String,
    locationId: r['location_id'] as String,
    storagePath: r['storage_path'] as String,
    createdAt:
        DateTime.tryParse(r['created_at'] as String? ?? '')?.toLocal() ??
        DateTime.now(),
    caption: r['caption'] as String?,
  );
}

/// Everything the collection needs for one signed-in explorer.
class CollectionSnapshot {
  const CollectionSnapshot({
    this.discoveries = const [],
    this.saved = const [],
    this.photos = const [],
  });

  final List<UserDiscovery> discoveries;
  final List<SavedLocation> saved;
  final List<PhotoMemory> photos;
}
