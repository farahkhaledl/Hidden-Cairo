/// One titled passage of a landmark's historical story.
class StorySection {
  const StorySection({required this.title, required this.body});

  final String title;
  final String body;
}

/// Member 4's historical content for one landmark. The landmark's name,
/// image, address and short facts come from Member 2's `Location`.
class LandmarkStory {
  const LandmarkStory({
    required this.locationId,
    required this.era,
    required this.period,
    required this.sortYear,
    required this.intro,
    required this.sections,
    required this.significance,
    required this.highlights,
  });

  /// Member 2's canonical location id.
  final String locationId;

  /// Dynasty or era label, e.g. "Bahri Mamluk Era".
  final String era;

  /// Construction period or relevant date, e.g. "1356 – 1363 CE".
  final String period;

  /// Year used to order landmarks chronologically.
  final int sortYear;

  /// Short introductory paragraph.
  final String intro;

  /// The full story, split into readable passages.
  final List<StorySection> sections;

  /// Historical and cultural significance.
  final String significance;

  /// Interesting facts.
  final List<String> highlights;
}
