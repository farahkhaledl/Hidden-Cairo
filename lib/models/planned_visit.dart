/// A visit the user plans to make to a landmark.
///
/// Stored only on this device, in SQLite (see `LocalDatabase`).
class PlannedVisit {
  const PlannedVisit({
    this.id,
    required this.locationId,
    required this.locationName,
    required this.visitDate,
    this.note = '',
  });

  /// Row id from SQLite. Null until the visit is saved.
  final int? id;
  final String locationId;
  final String locationName;
  final DateTime visitDate;
  final String note;

  /// A copy with a new date (used when editing a visit).
  PlannedVisit copyWith({DateTime? visitDate}) {
    return PlannedVisit(
      id: id,
      locationId: locationId,
      locationName: locationName,
      visitDate: visitDate ?? this.visitDate,
      note: note,
    );
  }

  /// Converts the object to a row for SQLite.
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'location_id': locationId,
      'location_name': locationName,
      // SQLite has no date type, so the date is saved as text.
      'visit_date': visitDate.toIso8601String(),
      'note': note,
    };
  }

  /// Builds the object from a SQLite row.
  factory PlannedVisit.fromMap(Map<String, Object?> map) {
    return PlannedVisit(
      id: map['id'] as int?,
      locationId: map['location_id'] as String,
      locationName: map['location_name'] as String,
      visitDate: DateTime.parse(map['visit_date'] as String),
      note: (map['note'] as String?) ?? '',
    );
  }
}
