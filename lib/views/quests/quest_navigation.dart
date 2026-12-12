import 'package:flutter/widgets.dart';

import '../../controllers/quest_controller.dart';
import '../../core/routing/app_routes.dart';
import '../../models/quests/quest.dart';

/// Route arguments for a single quest step.
class QuestStepArgs {
  const QuestStepArgs(this.questId, this.stepId);
  final String questId;
  final String stepId;
}

/// Routes the explorer to the right screen for a quest's saved state, so
/// "Continue" always resumes where they left off.
abstract final class QuestNav {
  /// Name + arguments of the screen for the quest's current position.
  static (String, Object) currentRoute(QuestController c, String questId) {
    final progress = c.progressFor(questId);
    final step = c.currentStep(questId);
    if (progress == null) return (AppRoutes.questDetails, questId);
    if (progress.isCompleted || step == null) {
      return (AppRoutes.questResults, questId);
    }
    final result = progress.resultFor(step.id);
    if (result.outcome.isDone) {
      return (
        AppRoutes.questChallengeComplete,
        QuestStepArgs(questId, step.id),
      );
    }
    if (!result.clueSolved) return (AppRoutes.questClue, questId);
    return (challengeRoute(step), questId);
  }

  /// Quick Choice and Photo Hunt keep their own pages; every other
  /// mechanic is rendered by the shared interactive challenge host.
  static String challengeRoute(QuestStep step) => switch (step.challenge) {
    QuizChallenge() => AppRoutes.questQuiz,
    PhotoChallenge() => AppRoutes.questPhoto,
    SpotDetailChallenge() ||
    MatchPairsChallenge() ||
    FindClueChallenge() ||
    OrderChallenge() ||
    MapHuntChallenge() => AppRoutes.questPlay,
  };

  /// Pushes the current screen on top of Quest Details.
  static Future<void> openCurrent(
    BuildContext context,
    QuestController c,
    String questId,
  ) {
    final (name, args) = currentRoute(c, questId);
    return Navigator.of(context).pushNamed(name, arguments: args);
  }

  /// Replaces the current flow screen (clue → challenge → completion → …),
  /// so Back always returns to Quest Details with progress kept.
  static Future<void> replaceWithCurrent(
    BuildContext context,
    QuestController c,
    String questId,
  ) {
    final (name, args) = currentRoute(c, questId);
    return Navigator.of(context).pushReplacementNamed(name, arguments: args);
  }

  /// Pops back to the quest list (or the first screen if it isn't open).
  static void backToQuests(BuildContext context) {
    Navigator.of(
      context,
    ).popUntil((r) => r.settings.name == AppRoutes.quests || r.isFirst);
  }
}
