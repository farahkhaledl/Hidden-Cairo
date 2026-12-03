import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/models/gamification/achievement.dart';
import 'package:hidden_cairo/models/gamification/app_notification.dart';
import 'package:hidden_cairo/models/gamification/badge.dart';
import 'package:hidden_cairo/models/gamification/monthly_challenge.dart';
import 'package:hidden_cairo/models/gamification/gamification_event.dart';
import 'package:hidden_cairo/models/gamification/leaderboard_entry.dart';
import 'package:hidden_cairo/models/gamification/streak_info.dart';
import 'package:hidden_cairo/models/gamification/xp_progress.dart';

void main() {
  group('XpSummary & XpTransaction', () {
    test('XpSummary.fromMap parses valid row and derives LevelInfo', () {
      final summary = XpSummary.fromMap({
        'user_id': 'u-1',
        'total_xp': 350,
        'weekly_xp': 120,
        'level': 3,
        'current_streak': 4,
        'longest_streak': 9,
        'last_active_date': '2026-12-03',
        'pinned_badge_id': 'b-1',
        'updated_at': '2026-12-03T10:00:00Z',
      });

      expect(summary.userId, 'u-1');
      expect(summary.totalXp, 350);
      expect(summary.weeklyXp, 120);
      expect(summary.level, 3);
      expect(summary.levelInfo.level, 3);
      expect(summary.levelInfo.title, 'Alleyway Scout');
      expect(summary.currentStreak, 4);
      expect(summary.longestStreak, 9);
      expect(summary.pinnedBadgeId, 'b-1');
    });

    test('XpSummary.fromMap throws FormatException when user_id is missing', () {
      expect(() => XpSummary.fromMap({'total_xp': 10}), throwsFormatException);
    });

    test('XpTransaction.fromMap maps known and unknown sources safely', () {
      final tx = XpTransaction.fromMap({
        'id': 'tx-1',
        'user_id': 'u-1',
        'amount': 150,
        'source': 'quest_completion',
        'reference_id': 'quest-42',
        'description': 'Completed Khan El-Khalili Mystery',
        'created_at': '2026-12-03T12:00:00Z',
      });

      expect(tx.source, XpSource.questCompletion);
      expect(tx.amount, 150);

      final unknown = XpTransaction.fromMap({
        'id': 'tx-2',
        'user_id': 'u-1',
        'amount': 25,
        'source': 'future_source_type',
        'created_at': '2026-12-03T12:00:00Z',
      });
      expect(unknown.source, XpSource.other);
    });
  });

  group('Achievement & UserAchievement', () {
    test('parses Achievement and clamps progressFraction to 0..1', () {
      final ach = Achievement.fromMap({
        'id': 'a-1',
        'code': 'first_discovery',
        'title': 'First Footsteps',
        'description': 'Discover 5 hidden Cairo landmarks.',
        'category': 'exploration',
        'icon_key': 'compass',
        'target_value': 5,
        'xp_reward': 100,
        'sort_order': 1,
      });

      final partial = UserAchievement(achievement: ach, progress: 2);
      expect(partial.isUnlocked, isFalse);
      expect(partial.progressFraction, closeTo(0.4, 0.001));

      final done = UserAchievement(
        achievement: ach,
        progress: 9,
        unlockedAt: DateTime(2026, 12, 3),
      );
      expect(done.isUnlocked, isTrue);
      expect(done.progressFraction, 1.0);
    });
  });

  group('GamificationBadge & UserBadge', () {
    test('parses badge tiers and tracks earned/pinned states', () {
      final badge = GamificationBadge.fromMap({
        'id': 'b-1',
        'code': 'sphinx_eye',
        'title': 'Eye of the Sphinx',
        'description': 'Master of hidden photographic clues.',
        'tier': 'gold',
        'icon_key': 'eye',
        'achievement_id': 'a-1',
        'sort_order': 2,
      });

      expect(badge.tier, BadgeTier.gold);

      final locked = UserBadge(badge: badge);
      expect(locked.isEarned, isFalse);
      expect(locked.isPinned, isFalse);

      final pinned = locked.copyWith(earnedAt: DateTime(2026, 12, 3), isPinned: true);
      expect(pinned.isEarned, isTrue);
      expect(pinned.isPinned, isTrue);
    });
  });

  group('LeaderboardEntry', () {
    test('parses RPC row and identifies current user', () {
      final entry = LeaderboardEntry.fromMap(
        {
          'rank': 1,
          'user_id': 'u-99',
          'display_name': '@nile_scout',
          'avatar_path': 'u-99/1700000000000.jpg',
          'xp': 1420,
          'level': 5,
          'pinned_badge_code': 'cairo_keeper',
        },
        currentUserId: 'u-99',
      );

      expect(entry.rank, 1);
      expect(entry.displayName, '@nile_scout');
      expect(entry.isCurrentUser, isTrue);
      expect(entry.xp, 1420);
      expect(entry.level, 5);
    });
  });

  group('MonthlyChallenge & UserMonthlyChallenge', () {
    test('canClaim is true only when completed and not yet claimed', () {
      final challenge = MonthlyChallenge.fromMap({
        'id': 'dc-1',
        'code': 'monthly_discover_4',
        'title': 'Neighborhood Stroll',
        'description': 'Discover 2 landmarks today.',
        'challenge_type': 'discover_landmarks',
        'target_value': 2,
        'xp_reward': 60,
        'active_month': '2026-12-01',
      });

      final inProgress = UserMonthlyChallenge(challenge: challenge, progress: 1);
      expect(inProgress.isCompleted, isFalse);
      expect(inProgress.canClaim, isFalse);

      final completed = inProgress.copyWith(
        progress: 2,
        completedAt: DateTime(2026, 12, 3, 14),
      );
      expect(completed.isCompleted, isTrue);
      expect(completed.isClaimed, isFalse);
      expect(completed.canClaim, isTrue);

      final claimed = completed.copyWith(claimedAt: DateTime(2026, 12, 3, 15));
      expect(claimed.isClaimed, isTrue);
      expect(claimed.canClaim, isFalse);
    });
  });

  group('StreakInfo & AppNotification & GamificationEvent', () {
    test('AppNotification.fromMap parses type, payload and read status', () {
      final n = AppNotification.fromMap({
        'id': 'n-1',
        'user_id': 'u-1',
        'type': 'level_up',
        'title': 'Level 3 Reached!',
        'body': 'You are now an Alleyway Scout.',
        'payload': {'level': 3},
        'is_read': false,
        'created_at': '2026-12-03T15:00:00Z',
      });

      expect(n.type, NotificationType.levelUp);
      expect(n.isRead, isFalse);
      expect(n.payload['level'], 3);
      expect(n.copyWith(isRead: true).isRead, isTrue);
    });

    test('StreakInfo exposes basic streak state cleanly', () {
      final info = StreakInfo(
        currentStreak: 5,
        longestStreak: 12,
        lastActiveDate: DateTime(2026, 12, 3),
        checkedInToday: true,
        atRisk: false,
        recentDays: [
          StreakDayStatus(date: DateTime(2026, 12, 3), isActive: true, isToday: true),
        ],
        nextMilestone: 7,
      );
      expect(info.currentStreak, 5);
      expect(info.nextMilestone, 7);
    });

    test('GamificationEvent factories provide sensible default XP and sources', () {
      final landmark = GamificationEvent.landmarkDiscovered(
        landmarkId: 'lm-1',
        landmarkName: 'Al-Muizz Street',
      );
      expect(landmark.xpAmount, 75);
      expect(landmark.source, XpSource.landmarkDiscovery);

      final quest = GamificationEvent.questCompleted(
        questId: 'q-1',
        questTitle: 'Citadel Secrets',
      );
      expect(quest.xpAmount, 150);
      expect(quest.source, XpSource.questCompletion);

      final photo = GamificationEvent.photoChallengeSubmitted(
        challengeId: 'p-1',
        title: 'Sunset over Bab Zuweila',
      );
      expect(photo.xpAmount, 75);
      expect(photo.source, XpSource.photoChallenge);

      final story = GamificationEvent.storyUnlocked(
        storyId: 's-1',
        storyTitle: 'Legend of Al-Hakim',
      );
      expect(story.xpAmount, 40);
      expect(story.source, XpSource.storyUnlock);
    });
  });
}

