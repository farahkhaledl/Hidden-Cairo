import 'package:flutter/material.dart';

import 'controllers/auth_controller.dart';
import 'controllers/auth_scope.dart';
import 'controllers/gamification_controller.dart';
import 'controllers/gamification_scope.dart';
import 'controllers/leaderboard_controller.dart';
import 'controllers/notification_controller.dart';
import 'controllers/profile_controller.dart';
import 'controllers/quest_controller.dart';
import 'controllers/quest_scope.dart';
import 'core/routing/app_router.dart';
import 'core/routing/app_routes.dart';
import 'core/theme/hc_theme.dart';
import 'repositories/gamification_repository.dart';
import 'repositories/leaderboard_repository.dart';
import 'repositories/notification_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/quest_repository.dart';
import 'repositories/sandbox_gamification_store.dart';
import 'services/auth_service.dart';
import 'services/avatar_storage_service.dart';
import 'services/quest_photo_picker.dart';
import 'views/auth/auth_gate.dart';
import 'views/auth/auth_routes.dart';
import 'views/explore/explore_routes.dart';
import 'views/explore/explore_shell.dart';
import 'views/gamification/gamification_profile_extensions.dart';
import 'views/gamification/gamification_routes.dart';
import 'views/quests/quest_routes.dart';

/// Root widget: theme, auth/profile + gamification state, and guarded routes.
///
/// Registers Member 1 (Auth/Profile), Member 2 (Explore/Map), Member 3
/// (Quests/Challenges) and Member 5 (Gamification/Social) routes and
/// extensions.
class HiddenCairoApp extends StatefulWidget {
  const HiddenCairoApp({
    super.key,
    this.authController,
    this.profileController,
    this.gamificationController,
    this.leaderboardController,
    this.notificationController,
    this.questController,
    this.questPhotoPicker,
  });

  /// Injection points for tests; production builds the Supabase-backed ones.
  final AuthController? authController;
  final ProfileController? profileController;
  final GamificationController? gamificationController;
  final LeaderboardController? leaderboardController;
  final NotificationController? notificationController;
  final QuestController? questController;
  final QuestPhotoPicker? questPhotoPicker;

  @override
  State<HiddenCairoApp> createState() => _HiddenCairoAppState();
}

class _HiddenCairoAppState extends State<HiddenCairoApp> {
  late final AuthController _auth;
  late final ProfileController _profile;
  late final GamificationDataModeHolder _dataModeHolder;
  late final NotificationController _notifications;
  late final LeaderboardController _leaderboard;
  late final GamificationController _gamification;
  late final QuestController _quests;
  late final QuestPhotoPicker _questPhotoPicker;

  @override
  void initState() {
    super.initState();
    if (!AppRouter.isRegistered(AppRoutes.login)) registerAuthRoutes();
    if (!AppRouter.isRegistered(AppRoutes.explore)) registerExploreRoutes();
    if (!AppRouter.isRegistered(AppRoutes.explorerDashboard)) {
      registerGamificationRoutes();
    }
    if (!AppRouter.isRegistered(AppRoutes.quests)) registerQuestRoutes();
    registerGamificationProfileExtensions();

    final avatarStorage = SupabaseAvatarStorageService();
    _auth =
        widget.authController ?? (AuthController(SupabaseAuthService())..start());
    _profile = widget.profileController ??
        ProfileController(
          auth: _auth,
          repository: SupabaseProfileRepository(),
          storage: avatarStorage,
        );

    _dataModeHolder = GamificationDataModeHolder(
      initial: GamificationDataMode.live,
    );

    _notifications = widget.notificationController ??
        NotificationController(
          auth: _auth,
          repository: SwitchableNotificationRepository(
            live: SupabaseNotificationRepository(),
            holder: _dataModeHolder,
          ),
        );

    _leaderboard = widget.leaderboardController ??
        LeaderboardController(
          auth: _auth,
          repository: SwitchableLeaderboardRepository(
            live: SupabaseLeaderboardRepository(),
            holder: _dataModeHolder,
          ),
          storage: avatarStorage,
        );

    _gamification = widget.gamificationController ??
        GamificationController(
          auth: _auth,
          repository: SwitchableGamificationRepository(
            live: SupabaseGamificationRepository(),
            holder: _dataModeHolder,
          ),
          onDataMutated: () async {
            await Future.wait([
              _notifications.load(),
              _leaderboard.load(),
            ]);
          },
        );

    // Member 3: quest XP goes through Member 5's trackEvent, whose award_xp
    // RPC ignores a repeated `quest:<id>` reference.
    _quests = widget.questController ??
        QuestController(
          auth: _auth,
          repository: SupabaseQuestRepository(),
          rewardSink: (event) => _gamification.trackEvent(event),
        );
    _questPhotoPicker = widget.questPhotoPicker ?? DeviceQuestPhotoPicker();
  }

  @override
  void dispose() {
    if (widget.questController == null) _quests.dispose();
    if (widget.gamificationController == null) _gamification.dispose();
    if (widget.leaderboardController == null) _leaderboard.dispose();
    if (widget.notificationController == null) _notifications.dispose();
    if (widget.profileController == null) _profile.dispose();
    if (widget.authController == null) _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      auth: _auth,
      profile: _profile,
      child: GamificationScope(
        gamification: _gamification,
        leaderboard: _leaderboard,
        notifications: _notifications,
        dataModeHolder: _dataModeHolder,
        child: QuestScope(
          controller: _quests,
          photoPicker: _questPhotoPicker,
          child: MaterialApp(
            title: 'Hidden Cairo',
            debugShowCheckedModeBanner: false,
            theme: HcTheme.dark(),
            darkTheme: HcTheme.dark(),
            themeMode: ThemeMode.dark,
            home: AuthGate(signedInBuilder: (_) => const ExploreShell()),
            onGenerateRoute: (settings) => AppRouter.onGenerateRoute(
              settings,
              auth: _auth,
              loginRoute: AppRoutes.login,
            ),
          ),
        ),
      ),
    );
  }
}
