import 'dart:ui' show Offset, Rect;

import '../../core/constants/cairo_locations.dart';
import '../location.dart';

/// How demanding a quest is (shown as a chip on quest cards).
enum QuestDifficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  const QuestDifficulty(this.label);
  final String label;
}

/// The interaction that closes a quest step. Each kind has one reusable
/// renderer; the step's [QuestChallenge] payload configures it.
enum QuestChallengeType {
  /// One short question with 2–3 options. Used sparingly.
  quiz('Quick Choice', 'Pick the right answer'),

  /// Capture a feature with the camera or gallery (stored for review).
  photo('Photo Hunt', 'Capture it with your camera'),

  /// Find where a close-up comes from by tapping the larger picture.
  spotDetail('Spot the Detail', 'Tap the detail in the picture'),

  /// Tap a name, then the card it belongs to.
  matchPairs('Match the Pairs', 'Pair each card with its match'),

  /// Pick the picture that answers a short visual riddle.
  findClue('Find the Clue', 'Pick the matching picture'),

  /// Tap events in the order they happened.
  order('Put It in Order', 'Tap them in the right order'),

  /// Find a landmark's pin on the Hidden Cairo map.
  mapHunt('Map Hunt', 'Find the pin on the map');

  const QuestChallengeType(this.label, this.howTo);
  final String label;

  /// One-line explanation of how to play.
  final String howTo;

  /// True for every mechanic that is not a knowledge question.
  bool get isInteractive => this != quiz;
}

/// Where a quest stands for the signed-in explorer.
///
/// [locked] and [available] are derived (prerequisites / no progress yet);
/// [inProgress] and [completed] come from saved progress.
enum QuestStatus {
  locked('Locked'),
  available('Available'),
  inProgress('In Progress'),
  completed('Completed');

  const QuestStatus(this.label);
  final String label;
}

/// A short, atmospheric clue read before a challenge. No typed answers:
/// the challenge itself is the puzzle.
class QuestClue {
  const QuestClue({required this.text, this.hint});

  /// One sentence that sets the scene.
  final String text;

  /// Optional tap-to-reveal hint for the challenge.
  final String? hint;
}

// ------------------------------------------------------------------ answers

/// What the explorer did in a challenge. Validation lives on the challenge
/// ([QuestChallenge.check]), never in widgets.
sealed class ChallengeAnswer {
  const ChallengeAnswer();
}

/// An option index (Quick Choice, Find the Clue).
final class ChoiceAnswer extends ChallengeAnswer {
  const ChoiceAnswer(this.index);
  final int index;
}

/// A tap on a picture, in 0..1 coordinates of the picture (Spot the Detail).
final class SpotAnswer extends ChallengeAnswer {
  const SpotAnswer(this.point);
  final Offset point;
}

/// Left index -> right index, both indices into [MatchPairsChallenge.pairs].
final class MatchAnswer extends ChallengeAnswer {
  const MatchAnswer(this.pairs);
  final Map<int, int> pairs;
}

/// Item indices (into [OrderChallenge.items]) in the order the explorer chose.
final class OrderAnswer extends ChallengeAnswer {
  const OrderAnswer(this.order);
  final List<int> order;
}

/// The location whose map pin the explorer tapped (Map Hunt).
final class MapAnswer extends ChallengeAnswer {
  const MapAnswer(this.locationId);
  final String locationId;
}

// --------------------------------------------------------------- challenges

/// The challenge that completes a quest step.
sealed class QuestChallenge {
  const QuestChallenge();
  QuestChallengeType get type;

  /// One-sentence instruction shown above the interaction.
  String get prompt;

  /// True when [answer] has the right shape for this challenge (correct
  /// type, indices in range). Malformed answers are rejected, not graded.
  bool isWellFormed(ChallengeAnswer answer);

  /// True when [answer] solves the challenge. Only call when well-formed.
  bool check(ChallengeAnswer answer);
}

/// Quick Choice: one friendly question with 2–3 options.
final class QuizChallenge extends QuestChallenge {
  const QuizChallenge({
    required this.question,
    required this.options,
    required this.correctIndex,
  }); // correctIndex range is verified for the whole catalog in unit tests.

  final String question;
  final List<String> options;

  /// Index into [options] of the correct answer. Validation always uses this
  /// field, never the display order.
  final int correctIndex;

  bool isCorrect(int selectedIndex) => selectedIndex == correctIndex;

  @override
  String get prompt => question;

  @override
  QuestChallengeType get type => QuestChallengeType.quiz;

  @override
  bool isWellFormed(ChallengeAnswer a) =>
      a is ChoiceAnswer && a.index >= 0 && a.index < options.length;

  @override
  bool check(ChallengeAnswer a) => a is ChoiceAnswer && isCorrect(a.index);
}

/// Photo Hunt. Submissions are stored for review: the app never claims a
/// photo was automatically verified.
final class PhotoChallenge extends QuestChallenge {
  const PhotoChallenge({required this.instruction, required this.lookFor});

  /// What to capture, e.g. "Capture the spiral minaret".
  final String instruction;

  /// Short framing tip shown over the viewfinder.
  final String lookFor;

  @override
  String get prompt => instruction;

  @override
  QuestChallengeType get type => QuestChallengeType.photo;

  // Photos are submitted through QuestController.submitPhoto, not graded.
  @override
  bool isWellFormed(ChallengeAnswer a) => false;

  @override
  bool check(ChallengeAnswer a) => false;
}

/// Spot the Detail: a close-up cropped from [image] is shown as the
/// reference; the explorer taps where it appears in the full picture.
final class SpotDetailChallenge extends QuestChallenge {
  const SpotDetailChallenge({
    required this.prompt,
    required this.image,
    required this.targets,
    this.tolerance = 0.04,
  });

  @override
  final String prompt;

  /// Square asset the detail is found in.
  final String image;

  /// Areas (0..1 of the picture) that count as a hit. The first is also
  /// the area cropped for the close-up reference.
  final List<Rect> targets;

  /// Extra margin around each target so near-misses on a phone still count.
  final double tolerance;

  Rect get reference => targets.first;

  @override
  QuestChallengeType get type => QuestChallengeType.spotDetail;

  @override
  bool isWellFormed(ChallengeAnswer a) =>
      a is SpotAnswer &&
      a.point.dx >= 0 &&
      a.point.dx <= 1 &&
      a.point.dy >= 0 &&
      a.point.dy <= 1;

  @override
  bool check(ChallengeAnswer a) =>
      a is SpotAnswer &&
      targets.any((t) => t.inflate(tolerance).contains(a.point));
}

/// One pair in [MatchPairsChallenge].
class MatchPair {
  const MatchPair(this.left, this.right);
  final String left;
  final String right;
}

/// Match the Pairs: 3–4 short cards, each with exactly one partner.
final class MatchPairsChallenge extends QuestChallenge {
  const MatchPairsChallenge({required this.prompt, required this.pairs});

  @override
  final String prompt;

  /// Correct pairs; the right-hand cards are shown in [rightDisplayOrder].
  final List<MatchPair> pairs;

  /// Order the right-hand cards are shown in: rotated by one so no card sits
  /// beside its partner.
  List<int> get rightDisplayOrder => [
    for (var i = 0; i < pairs.length; i++) (i + 1) % pairs.length,
  ];

  bool isPair(int left, int right) => left == right;

  @override
  QuestChallengeType get type => QuestChallengeType.matchPairs;

  @override
  bool isWellFormed(ChallengeAnswer a) =>
      a is MatchAnswer &&
      a.pairs.length == pairs.length &&
      a.pairs.entries.every(
        (e) =>
            e.key >= 0 &&
            e.key < pairs.length &&
            e.value >= 0 &&
            e.value < pairs.length,
      );

  @override
  bool check(ChallengeAnswer a) =>
      a is MatchAnswer &&
      a.pairs.length == pairs.length &&
      a.pairs.entries.every((e) => isPair(e.key, e.value));
}

/// Find the Clue: a short riddle answered by picking one of 2–4 landmark
/// pictures. Choices reference Member 2's canonical location ids.
final class FindClueChallenge extends QuestChallenge {
  const FindClueChallenge({
    required this.prompt,
    required this.locationIds,
    required this.correctIndex,
  });

  @override
  final String prompt;
  final List<String> locationIds;
  final int correctIndex;

  List<Location> get choices => [
    for (final id in locationIds)
      if (CairoLocations.byId(id) case final l?) l,
  ];

  @override
  QuestChallengeType get type => QuestChallengeType.findClue;

  @override
  bool isWellFormed(ChallengeAnswer a) =>
      a is ChoiceAnswer && a.index >= 0 && a.index < locationIds.length;

  @override
  bool check(ChallengeAnswer a) => a is ChoiceAnswer && a.index == correctIndex;
}

/// Put It in Order: 3–4 verified events listed in their true order here and
/// shown shuffled ([displayOrder]).
final class OrderChallenge extends QuestChallenge {
  const OrderChallenge({required this.prompt, required this.items});

  @override
  final String prompt;

  /// Items in the correct order.
  final List<String> items;

  /// Shown order: rotated by half its length, so no item starts in place.
  List<int> get displayOrder {
    final n = items.length;
    return [for (var i = 0; i < n; i++) (i + (n + 1) ~/ 2) % n];
  }

  /// How many positions of [order] are already right (for retry feedback).
  int correctPositions(List<int> order) {
    var n = 0;
    for (var i = 0; i < order.length && i < items.length; i++) {
      if (order[i] == i) n++;
    }
    return n;
  }

  @override
  QuestChallengeType get type => QuestChallengeType.order;

  @override
  bool isWellFormed(ChallengeAnswer a) =>
      a is OrderAnswer &&
      a.order.length == items.length &&
      a.order.toSet().length == items.length &&
      a.order.every((i) => i >= 0 && i < items.length);

  @override
  bool check(ChallengeAnswer a) =>
      a is OrderAnswer && correctPositions(a.order) == items.length;
}

/// Map Hunt: find a landmark's pin on Member 2's illustrated Hidden Cairo
/// map (`CairoLocations.mapPositions`). The app has no live GPS, so this
/// is honest map exploration, not a location check-in.
final class MapHuntChallenge extends QuestChallenge {
  const MapHuntChallenge({
    required this.prompt,
    required this.targetLocationId,
  });

  @override
  final String prompt;
  final String targetLocationId;

  @override
  QuestChallengeType get type => QuestChallengeType.mapHunt;

  @override
  bool isWellFormed(ChallengeAnswer a) =>
      a is MapAnswer && CairoLocations.mapPositions.containsKey(a.locationId);

  @override
  bool check(ChallengeAnswer a) =>
      a is MapAnswer && a.locationId == targetLocationId;
}

// ------------------------------------------------------------------- quests

/// One ordered step of a quest: a short clue, an interaction, and a fact
/// revealed when it is done.
class QuestStep {
  const QuestStep({
    required this.id,
    required this.title,
    required this.clue,
    required this.challenge,
    required this.factIndex,
  });

  /// Stable id, unique within its quest (used in saved progress).
  final String id;
  final String title;
  final QuestClue clue;
  final QuestChallenge challenge;

  /// Index into the quest location's verified `historicalFacts`, revealed
  /// as the step's "discovery". Keeps facts in one curated place.
  final int factIndex;
}

/// A quest tied to one of the seven Hidden Cairo areas.
class Quest {
  const Quest({
    required this.id,
    required this.locationId,
    required this.title,
    required this.tagline,
    required this.description,
    required this.difficulty,
    required this.xpReward,
    required this.estimatedMinutes,
    required this.steps,
    this.prerequisiteQuestIds = const [],
  });

  /// Stable id (lowercase snake case), also the XP reference `quest:<id>`.
  final String id;

  /// Member 2's canonical location id from [CairoLocations].
  final String locationId;

  final String title;

  /// Short hook for cards.
  final String tagline;

  /// Mission briefing: one or two sentences.
  final String description;
  final QuestDifficulty difficulty;

  /// XP granted once, when every step is finished.
  final int xpReward;
  final int estimatedMinutes;
  final List<QuestStep> steps;

  /// Quests that must be completed before this one unlocks.
  final List<String> prerequisiteQuestIds;

  /// The linked landmark (null only if the catalog references a bad id).
  Location? get location => CairoLocations.byId(locationId);

  String get locationName => location?.name ?? 'Historic Cairo';

  /// The verified fact a step reveals, or null if the index is out of range.
  String? factFor(QuestStep step) {
    final facts = location?.historicalFacts ?? const <String>[];
    if (step.factIndex < 0 || step.factIndex >= facts.length) return null;
    return facts[step.factIndex];
  }

  /// Distinct mechanics used by this quest, in step order.
  List<QuestChallengeType> get mechanics =>
      <QuestChallengeType>{for (final s in steps) s.challenge.type}.toList();

  int get photoStepCount =>
      steps.where((s) => s.challenge is PhotoChallenge).length;

  int get quizStepCount =>
      steps.where((s) => s.challenge is QuizChallenge).length;

  QuestStep? stepById(String stepId) {
    for (final s in steps) {
      if (s.id == stepId) return s;
    }
    return null;
  }
}
