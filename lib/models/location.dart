/// Categories for Hidden Cairo exploration landmarks.
enum LocationCategory {
  historical('Historical'),
  cultural('Cultural'),
  religious('Religious'),
  architectural('Architectural'),
  hiddenGems('Hidden Gems');

  const LocationCategory(this.label);

  /// Human-readable category name for display and filtering.
  final String label;
}

/// Immutable data model representing a static Hidden Cairo landmark.
class Location {
  const Location({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.historicalFacts,
    required this.image,
    required this.address,
  });

  /// Stable unique identifier (slug) for the landmark.
  final String id;

  /// Display name of the landmark.
  final String name;

  /// Exploration category for grouping and filtering.
  final LocationCategory category;

  /// Concise overview of the landmark.
  final String description;

  /// Curated historical facts about the landmark.
  final List<String> historicalFacts;

  /// Asset path for the landmark's image.
  final String image;

  /// Street or district address in Cairo.
  final String address;

  Location copyWith({
    String? id,
    String? name,
    LocationCategory? category,
    String? description,
    List<String>? historicalFacts,
    String? image,
    String? address,
  }) {
    return Location(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      historicalFacts: historicalFacts ?? this.historicalFacts,
      image: image ?? this.image,
      address: address ?? this.address,
    );
  }
}
