import 'monthly_challenge.dart';
import 'xp_progress.dart';

/// High-level cross-module events that Members 2, 3, and 4 emit into Member 5's
/// `GamificationController.trackEvent(...)`.
///
/// Using these events lets any module trigger XP awards, multi-tier achievement
/// progress, badge unlocks, monthly challenges, and notifications in one call.
enum GamificationEventType {
  landmarkDiscovered,
  landmarkRiddleSolved,
  landmarkFavorited,
  questCompleted,
  photoChallengeSubmitted,
  storyUnlocked,
}

/// Structured event payload emitted when an explorer completes an activity.
class GamificationEvent {
  const GamificationEvent({
    required this.type,
    required this.referenceId,
    required this.description,
    required this.xpAmount,
    required this.source,
    required this.achievementCodes,
    required this.challengeType,
  });

  final GamificationEventType type;
  final String referenceId;
  final String description;
  final int xpAmount;
  final XpSource source;

  /// All achievement codes incremented (+1) by this event.
  final List<String> achievementCodes;

  /// Matching monthly challenge category incremented by this event.
  final MonthlyChallengeType challengeType;

  /// First-registered achievement code (convenience getter).
  String get achievementCode =>
      achievementCodes.isEmpty ? '' : achievementCodes.first;

  /// Emit when a user checks in / discovers one of the 7 Cairo landmarks.
  factory GamificationEvent.landmarkDiscovered({
    required String landmarkId,
    required String landmarkName,
    int xpAmount = 75,
  }) =>
      GamificationEvent(
        type: GamificationEventType.landmarkDiscovered,
        referenceId: 'landmark:$landmarkId',
        description: 'Discovered $landmarkName',
        xpAmount: xpAmount,
        source: XpSource.landmarkDiscovery,
        achievementCodes: const [
          'first_footsteps',
          'trail_of_three',
          'sacred_sanctuaries',
          'conqueror_of_seven',
        ],
        challengeType: MonthlyChallengeType.discoverLandmarks,
      );

  /// Emit when a user solves the historical riddle at a Cairo landmark.
  factory GamificationEvent.landmarkRiddleSolved({
    required String landmarkId,
    required String landmarkName,
    int xpAmount = 100,
  }) =>
      GamificationEvent(
        type: GamificationEventType.landmarkRiddleSolved,
        referenceId: 'riddle:$landmarkId',
        description: 'Solved riddle at $landmarkName',
        xpAmount: xpAmount,
        source: XpSource.questCompletion,
        achievementCodes: const ['chronicles_scholar', 'grand_historian'],
        challengeType: MonthlyChallengeType.completeQuests,
      );

  /// Emit when a user saves a Cairo landmark to their favorites for the first time.
  factory GamificationEvent.landmarkFavorited({
    required String landmarkId,
    required String landmarkName,
    int xpAmount = 25,
  }) =>
      GamificationEvent(
        type: GamificationEventType.landmarkFavorited,
        referenceId: 'favorite:$landmarkId',
        description: 'Saved $landmarkName to favorites',
        xpAmount: xpAmount,
        source: XpSource.favoriteSaved,
        achievementCodes: const ['cairo_curator'],
        challengeType: MonthlyChallengeType.saveFavorites,
      );

  /// Emit from Member 3 (Quests & Challenges) when a user completes a quest.
  factory GamificationEvent.questCompleted({
    required String questId,
    required String questTitle,
    int xpAmount = 150,
  }) =>
      GamificationEvent(
        type: GamificationEventType.questCompleted,
        referenceId: 'quest:$questId',
        description: 'Completed quest: $questTitle',
        xpAmount: xpAmount,
        source: XpSource.questCompletion,
        achievementCodes: const ['chronicles_scholar', 'grand_historian'],
        challengeType: MonthlyChallengeType.completeQuests,
      );

  /// Emit from Member 3 when a user submits a verified photo challenge.
  factory GamificationEvent.photoChallengeSubmitted({
    required String challengeId,
    required String title,
    int xpAmount = 75,
  }) =>
      GamificationEvent(
        type: GamificationEventType.photoChallengeSubmitted,
        referenceId: 'photo:$challengeId',
        description: 'Photo challenge: $title',
        xpAmount: xpAmount,
        source: XpSource.photoChallenge,
        achievementCodes: const ['lens_of_cairo'],
        challengeType: MonthlyChallengeType.submitPhotos,
      );

  /// Emit from Member 4 (Historical Content) when a user unlocks a story.
  factory GamificationEvent.storyUnlocked({
    required String storyId,
    required String storyTitle,
    int xpAmount = 40,
  }) =>
      GamificationEvent(
        type: GamificationEventType.storyUnlocked,
        referenceId: 'story:$storyId',
        description: 'Unlocked story: $storyTitle',
        xpAmount: xpAmount,
        source: XpSource.storyUnlock,
        achievementCodes: const ['cairo_curator'],
        challengeType: MonthlyChallengeType.unlockStories,
      );
}
