import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/core/constants/cairo_landmark_quests.dart';
import 'package:hidden_cairo/core/constants/cairo_locations.dart';
import 'package:hidden_cairo/core/errors/app_exception.dart';
import 'package:hidden_cairo/models/gamification/app_notification.dart';
import 'package:hidden_cairo/models/gamification/gamification_event.dart';
import 'package:hidden_cairo/models/gamification/leaderboard_entry.dart';
import 'package:hidden_cairo/models/gamification/xp_progress.dart';

import '../helpers/gamification_fakes.dart';

void main() {
  group('GamificationController', () {
    late GamificationTestHarness h;

    setUp(() async {
      h = GamificationTestHarness(signedIn: true);
      await h.gamificationController.load();
      await h.notificationController.load();
      await h.leaderboardController.load();
    });

    tearDown(() => h.dispose());

    test('loads initial summary, achievements, badges and challenges for signed-in user', () {
      final c = h.gamificationController;
      expect(c.summary, isNotNull);
      expect(c.summary!.totalXp, 0);
      expect(c.summary!.level, 1);
      expect(c.achievements, isNotEmpty);
      expect(c.badges, isNotEmpty);
      expect(c.monthlyChallenges, isNotEmpty);
    });

    test('clears all state on sign-out', () async {
      await h.authController.signOut();
      expect(h.gamificationController.summary, isNull);
      expect(h.gamificationController.achievements, isEmpty);
      expect(h.notificationController.notifications, isEmpty);
      expect(h.leaderboardController.entries, isEmpty);
    });

    test('awardXp updates totalXp, weeklyXp, level and emits level-up notification', () async {
      await h.gamificationController.awardXp(
        amount: 120,
        source: XpSource.questCompletion,
        referenceId: 'q-1',
        description: 'Solved Citadel Mystery',
      );

      expect(h.gamificationController.summary!.totalXp, 120);
      expect(h.gamificationController.summary!.level, 2);
      expect(h.gamificationController.transactions.first.amount, 120);
      expect(
        h.notificationController.notifications
            .any((n) => n.type == NotificationType.levelUp),
        isTrue,
      );
    });

    test('awardXp is idempotent when called twice with the same source and referenceId', () async {
      await h.gamificationController.awardXp(
        amount: 50,
        source: XpSource.landmarkDiscovery,
        referenceId: 'lm-same',
        description: 'Bab Zuweila',
      );
      await h.gamificationController.awardXp(
        amount: 50,
        source: XpSource.landmarkDiscovery,
        referenceId: 'lm-same',
        description: 'Bab Zuweila',
      );

      expect(h.gamificationController.summary!.totalXp, 50);
    });

    test('trackEvent advances achievements, unlocks linked badge, and progresses monthly challenge', () async {
      for (var i = 1; i <= 4; i++) {
        await h.gamificationController.trackEvent(
          GamificationEvent.landmarkDiscovered(
            landmarkId: 'lm-$i',
            landmarkName: 'Landmark $i',
          ),
        );
      }

      final firstFootsteps = h.gamificationController.achievements
          .firstWhere((a) => a.achievement.code == 'first_footsteps');
      expect(firstFootsteps.isUnlocked, isTrue);
      final trailOfThree = h.gamificationController.achievements
          .firstWhere((a) => a.achievement.code == 'trail_of_three');
      expect(trailOfThree.isUnlocked, isTrue);

      final linkedBadge = h.gamificationController.badges
          .firstWhere((b) => b.badge.code == 'bab_zuweila_sentry');
      expect(linkedBadge.isEarned, isTrue);

      final discoverChallenge = h.gamificationController.monthlyChallenges
          .firstWhere((dc) => dc.challenge.code == 'monthly_discover_4');
      expect(discoverChallenge.canClaim, isTrue);

      expect(
        h.notificationController.notifications
            .any((n) => n.type == NotificationType.achievementUnlocked),
        isTrue,
      );
      expect(
        h.notificationController.notifications
            .any((n) => n.type == NotificationType.badgeEarned),
        isTrue,
      );
    });

    test('claimMonthlyChallenge awards XP once and blocks double-claiming', () async {
      for (var i = 1; i <= 3; i++) {
        await h.gamificationController.trackEvent(
          GamificationEvent.landmarkRiddleSolved(
            landmarkId: 'riddle-$i',
            landmarkName: 'Landmark $i',
          ),
        );
      }
      final challenge = h.gamificationController.monthlyChallenges
          .firstWhere((dc) => dc.challenge.code == 'monthly_riddles_3');
      expect(challenge.canClaim, isTrue);

      final xpBefore = h.gamificationController.summary!.totalXp;
      await h.gamificationController.claimMonthlyChallenge(challenge.challenge.id);
      expect(
        h.gamificationController.summary!.totalXp,
        xpBefore + challenge.challenge.xpReward,
      );

      await expectLater(
        () => h.gamificationController.claimMonthlyChallenge(challenge.challenge.id),
        throwsA(isA<GamificationFailure>()),
      );
    });

    test('pinBadge succeeds for earned badges and rejects unearned badges', () async {
      final unearned = h.gamificationController.badges.first;
      await expectLater(
        () => h.gamificationController.pinBadge(unearned.badge.id),
        throwsA(isA<GamificationFailure>()),
      );

      // Earn first badge via the first landmark discovery
      for (var i = 1; i <= 1; i++) {
        await h.gamificationController.trackEvent(
          GamificationEvent.landmarkDiscovered(
            landmarkId: 'pin-lm-$i',
            landmarkName: 'Site $i',
          ),
        );
      }
      final earned = h.gamificationController.badges
          .firstWhere((b) => b.badge.code == 'bab_zuweila_sentry');
      await h.gamificationController.pinBadge(earned.badge.id);

      expect(h.gamificationController.pinnedBadge?.badge.id, earned.badge.id);
    });

    test('7 real Cairo landmarks: discover once, solve riddle once, conquer all 7', () async {
      final c = h.gamificationController;
      expect(CairoLocations.all, hasLength(7));

      final first = CairoLocations.all.first;
      expect(await c.discoverLandmark(first), isTrue);
      expect(await c.discoverLandmark(first), isFalse, reason: 'no double XP');
      expect(c.isLandmarkDiscovered(first.id), isTrue);
      expect(c.summary!.totalXp, greaterThanOrEqualTo(75));

      expect(await c.solveLandmarkRiddle(first), isTrue);
      expect(await c.solveLandmarkRiddle(first), isFalse);
      expect(c.isRiddleSolved(first.id), isTrue);

      for (final loc in CairoLocations.all) {
        await c.discoverLandmark(loc);
        await c.solveLandmarkRiddle(loc);
      }
      expect(c.discoveredLandmarkIds, hasLength(7));
      expect(c.solvedRiddleIds, hasLength(7));
      final conqueror = c.achievements
          .firstWhere((a) => a.achievement.code == 'conqueror_of_seven');
      expect(conqueror.isUnlocked, isTrue);
      final keeper =
          c.badges.firstWhere((b) => b.badge.code == 'keeper_of_cairo');
      expect(keeper.isEarned, isTrue);
    });

    test('every landmark has a riddle with a valid correct answer', () {
      for (final loc in CairoLocations.all) {
        final r = CairoLandmarkQuests.riddleFor(loc.id);
        expect(r, isNotNull, reason: loc.name);
        expect(r!.correctIndex, inInclusiveRange(0, r.options.length - 1));
      }
    });

    test('recordDailyCheckIn starts streak and is idempotent on the same day', () async {
      await h.gamificationController.recordDailyCheckIn();
      expect(h.gamificationController.streakInfo.currentStreak, 1);
      expect(h.gamificationController.streakInfo.checkedInToday, isTrue);

      final xpAfterFirst = h.gamificationController.summary!.totalXp;
      await h.gamificationController.recordDailyCheckIn();
      expect(h.gamificationController.streakInfo.currentStreak, 1);
      expect(h.gamificationController.summary!.totalXp, xpAfterFirst);
    });
  });

  group('LeaderboardController', () {
    late GamificationTestHarness h;

    setUp(() async {
      h = GamificationTestHarness(signedIn: true);
      await h.leaderboardController.load();
    });

    tearDown(() => h.dispose());

    test('loads ranked entries, exposes podium, and switches between allTime and weekly', () async {
      expect(h.leaderboardController.entries, isNotEmpty);
      expect(h.leaderboardController.podium.length, lessThanOrEqualTo(3));
      expect(h.leaderboardController.currentUserEntry, isNotNull);

      await h.leaderboardController.setPeriod(LeaderboardPeriod.weekly);
      expect(h.leaderboardController.period, LeaderboardPeriod.weekly);
      expect(h.leaderboardController.entries, isNotEmpty);
    });
  });

  group('NotificationController', () {
    late GamificationTestHarness h;

    setUp(() async {
      h = GamificationTestHarness(signedIn: true);
      await h.notificationController.load();
    });

    tearDown(() => h.dispose());

    test('pushes notifications, tracks unread count, marks read, marks all read, and dismisses', () async {
      await h.notificationController.pushNotification(
        type: NotificationType.system,
        title: 'Welcome Explorer',
        body: 'Start your Cairo adventure.',
      );
      await h.notificationController.pushNotification(
        type: NotificationType.monthlyChallenge,
        title: 'New Challenge',
        body: 'Discover 2 landmarks today.',
      );

      expect(h.notificationController.unreadCount, 2);

      final firstId = h.notificationController.notifications.first.id;
      await h.notificationController.markAsRead(firstId);
      expect(h.notificationController.unreadCount, 1);

      await h.notificationController.markAllAsRead();
      expect(h.notificationController.unreadCount, 0);

      await h.notificationController.dismiss(firstId);
      expect(h.notificationController.notifications, hasLength(1));
    });
  });
}

