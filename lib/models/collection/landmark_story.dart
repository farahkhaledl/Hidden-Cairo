/// Member 4's historical story for one landmark, as plain text.
///
/// The landmark's name, image, address and short facts come from
/// Member 2's `Location`.
class LandmarkStory {
  const LandmarkStory({
    required this.locationId,
    required this.era,
    required this.period,
    required this.text,
  });

  /// Member 2's location id.
  final String locationId;

  /// Dynasty or era, e.g. "Mamluk Era".
  final String era;

  /// When it was built, e.g. "1356 – 1363 CE".
  final String period;

  /// The story: short paragraphs separated by a blank line.
  final String text;

  /// The story split into its paragraphs.
  List<String> get paragraphs => text.split('\n\n');

  /// The first paragraph, used as a short summary.
  String get summary => paragraphs.first;
}
