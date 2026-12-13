import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hidden_cairo/controllers/auth_scope.dart';
import 'package:hidden_cairo/controllers/collection_controller.dart';
import 'package:hidden_cairo/controllers/collection_scope.dart';
import 'package:hidden_cairo/controllers/favorites_controller.dart';
import 'package:hidden_cairo/controllers/quest_scope.dart';
import 'package:hidden_cairo/core/routing/app_router.dart';
import 'package:hidden_cairo/core/routing/app_routes.dart';
import 'package:hidden_cairo/core/theme/hc_motion.dart';
import 'package:hidden_cairo/core/theme/hc_theme.dart';
import 'package:hidden_cairo/repositories/collection_repository.dart';
import 'package:hidden_cairo/views/auth/auth_routes.dart';
import 'package:hidden_cairo/views/collection/collection_routes.dart';
import 'package:hidden_cairo/views/explore/explore_routes.dart';
import 'package:hidden_cairo/views/quests/quest_routes.dart';

import 'quest_fakes.dart';

/// Member 3's quest harness plus Member 4's collection on top of it,
/// bound to the quests the same way `app.dart` binds them.
class CollectionTestHarness extends QuestTestHarness {
  CollectionTestHarness({super.signedIn})
      : favorites = FavoritesController.instance,
        collectionRepo = InMemoryCollectionRepository() {
    favorites.clear();
    collection = CollectionController(
      auth: authController,
      repository: collectionRepo,
      favorites: favorites,
    )..bindQuests(quests);
  }

  final FavoritesController favorites;
  final InMemoryCollectionRepository collectionRepo;
  late final CollectionController collection;

  /// Lets queued futures (load, saves) complete.
  Future<void> settle() async {
    for (var i = 0; i < 8; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  @override
  Widget mount(Widget home, {bool reduceMotion = true}) {
    AppRouter.reset();
    registerAuthRoutes();
    registerQuestRoutes();
    registerExploreRoutes();
    registerCollectionRoutes();
    return ProviderScope(
      child: AuthScope(
      auth: authController,
      profile: profileController,
      child: QuestScope(
        controller: quests,
        photoPicker: picker,
        child: CollectionScope(
          controller: collection,
          photoPicker: picker,
          child: ReduceMotionScope(
            reduce: reduceMotion,
            child: MaterialApp(
              theme: HcTheme.dark(),
              home: home,
              onGenerateRoute: (s) => AppRouter.onGenerateRoute(
                s,
                auth: authController,
                loginRoute: AppRoutes.login,
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  @override
  void dispose() {
    collection.dispose();
    favorites.clear();
    super.dispose();
  }
}

