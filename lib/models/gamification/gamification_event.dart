import 'daily_challenge.dart';
import 'xp_progress.dart';

/// High-level cross-module events that Members 2, 3, and 4 emit into Member 5's
/// `GamificationController.trackEvent(...)`.
///
/// Using these events lets other modules trigger XP awards, achievement
/// progress, badge unlocks, daily challenges, and notifications with a single
/// method call.
enum GamificationEventType {
  landmarkDiscovered,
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
    required this.achievementCode,
    required this.challengeType,
  });

  final GamificationEventType type;
  final String referenceId;
  final String description;
  final int xpAmount;
  final XpSource source;

  /// Primary achievement code incremented by this event.
  final String achievementCode;

  /// Matching daily challenge category incremented by this event.
  final DailyChallengeType challengeType;

  /// Emit from Member 2 (Exploration & Map) when a user discovers a landmark.
  factory GamificationEvent.landmarkDiscovered({
    required String landmarkId,
    required String landmarkName,
    int xpAmount = 50,
  }) =>
      GamificationEvent(
        type: GamificationEventType.landmarkDiscovered,
        referenceId: 'landmark:$landmarkId',
        description: 'Discovered $landmarkName',
        xpAmount: xpAmount,
        source: XpSource.landmarkDiscovery,
        achievementCode: 'first_footsteps',
        challengeType: DailyChallengeType.discoverLandmarks,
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
        achievementCode: 'quest_seeker',
        challengeType: DailyChallengeType.completeQuests,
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
        achievementCode: 'lens_of_cairo',
        challengeType: DailyChallengeType.submitPhotos,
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
        achievementCode: 'story_keeper',
        challengeType: DailyChallengeType.unlockStories,
      );
}

