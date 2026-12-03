import '../../core/routing/app_router.dart';
import '../../core/routing/app_routes.dart';
import 'achievements_screen.dart';
import 'badges_screen.dart';
import 'explorer_dashboard_screen.dart';
import 'leaderboard_screen.dart';
import 'monthly_challenges_screen.dart';
import 'notifications_screen.dart';
import 'streaks_screen.dart';
import 'xp_level_progress_screen.dart';

/// Registers all 8 Member 5 (Gamification & Social) screens in [AppRouter].
void registerGamificationRoutes() {
  AppRouter.register(
    AppRoutes.explorerDashboard,
    (_, __) => const ExplorerDashboardScreen(),
  );
  AppRouter.register(
    AppRoutes.xpLevelProgress,
    (_, __) => const XpLevelProgressScreen(),
  );
  AppRouter.register(
    AppRoutes.achievements,
    (_, __) => const AchievementsScreen(),
  );
  AppRouter.register(
    AppRoutes.badges,
    (_, __) => const BadgesScreen(),
  );
  AppRouter.register(
    AppRoutes.leaderboard,
    (_, __) => const LeaderboardScreen(),
  );
  AppRouter.register(
    AppRoutes.monthlyChallenges,
    (_, __) => const MonthlyChallengesScreen(),
  );
  AppRouter.register(
    AppRoutes.streaks,
    (_, __) => const StreaksScreen(),
  );
  AppRouter.register(
    AppRoutes.notifications,
    (_, __) => const NotificationsScreen(),
  );
}
