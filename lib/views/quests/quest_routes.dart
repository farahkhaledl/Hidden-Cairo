import '../../core/routing/app_router.dart';
import '../../core/routing/app_routes.dart';
import '../../models/location.dart';
import 'challenge_completion_screen.dart';
import 'challenge_play_screen.dart';
import 'clue_screen.dart';
import 'photo_challenge_screen.dart';
import 'quest_details_screen.dart';
import 'quest_list_screen.dart';
import 'quest_navigation.dart';
import 'quest_results_screen.dart';
import 'quiz_challenge_screen.dart';
import 'widgets/quest_widgets.dart';

/// Registers Member 3's protected quest routes (the seven pages plus the
/// reusable interactive challenge host) with [AppRouter].
///
/// `AppRoutes.quests` is the route Member 2's Location Details already
/// opens (with the `Location` as argument) when it is registered.
void registerQuestRoutes() {
  AppRouter.register(
    AppRoutes.quests,
    (_, args) => QuestListScreen(location: args is Location ? args : null),
  );
  AppRouter.register(
    AppRoutes.questDetails,
    (_, args) =>
        args is String
            ? QuestDetailsScreen(questId: args)
            : const QuestMissingView(),
  );
  AppRouter.register(
    AppRoutes.questClue,
    (_, args) =>
        args is String ? ClueScreen(questId: args) : const QuestMissingView(),
  );
  AppRouter.register(
    AppRoutes.questQuiz,
    (_, args) =>
        args is String
            ? QuizChallengeScreen(questId: args)
            : const QuestMissingView(),
  );
  AppRouter.register(
    AppRoutes.questPhoto,
    (_, args) =>
        args is String
            ? PhotoChallengeScreen(questId: args)
            : const QuestMissingView(),
  );
  AppRouter.register(
    AppRoutes.questPlay,
    (_, args) =>
        args is String
            ? ChallengePlayScreen(questId: args)
            : const QuestMissingView(),
  );
  AppRouter.register(
    AppRoutes.questChallengeComplete,
    (_, args) =>
        args is QuestStepArgs
            ? ChallengeCompletionScreen(args: args)
            : const QuestMissingView(),
  );
  AppRouter.register(
    AppRoutes.questResults,
    (_, args) =>
        args is String
            ? QuestResultsScreen(questId: args)
            : const QuestMissingView(),
  );
}
