/// Route names used across Hidden Cairo.
///
/// Member 1 owns the auth/profile names below. Other members add their own
/// names here and register builders with [AppRouter.register].
abstract final class AppRoutes {
  /// Root: [AuthGate] decides between Login and the signed-in home.
  static const String root = '/';

  // Member 1 — Authentication & User Profile
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String settings = '/settings';

  // Member 2 — Exploration & Map
  static const String explore = '/explore';
  static const String categories = '/categories';
  static const String nearby = '/nearby';
  static const String filter = '/filter';
  static const String search = '/search';
  static const String locationDetails = '/location';

  // Member 3 — Quests & Challenges
  // `quests` takes an optional `Location` argument (Member 2's Location
  // Details passes one) to show that area's quests; the others take a
  // quest id `String`.
  static const String quests = '/quests';
  static const String questDetails = '/quests/details';
  static const String questClue = '/quests/clue';
  static const String questQuiz = '/quests/quiz';
  static const String questPhoto = '/quests/photo';
  static const String questPlay = '/quests/play';
  static const String questChallengeComplete = '/quests/complete';
  static const String questResults = '/quests/results';

  // Member 4 — Historical Content & Collection
  // `historicalStory`, `discoveryDetails` and `collectionDetails` take a
  // location id `String` (or Member 2's `Location`); `photoMemories` takes
  // an optional location id to pre-select.
  static const String collection = '/collection';
  static const String discoveredLocations = '/collection/discovered';
  static const String savedLocations = '/collection/saved';
  static const String photoMemories = '/collection/photos';
  static const String collectionDetails = '/collection/details';
  static const String historicalStory = '/collection/story';
  static const String discoveryDetails = '/collection/discovery';

  // Member 5 — Gamification & Social
  static const String explorerDashboard = '/gamification/dashboard';
  static const String xpLevelProgress = '/gamification/xp';
  static const String achievements = '/gamification/achievements';
  static const String badges = '/gamification/badges';
  static const String leaderboard = '/gamification/leaderboard';
  static const String monthlyChallenges = '/gamification/challenges';
  static const String streaks = '/gamification/streaks';
  static const String notifications = '/gamification/notifications';
}
