import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/services/streak_calculator.dart';
import 'package:hidden_cairo/services/xp_calculator.dart';

void main() {
  group('XpCalculator', () {
    test('xpRequiredForLevel follows progressive 50 * (L - 1) * L curve', () {
      expect(XpCalculator.xpRequiredForLevel(0), 0);
      expect(XpCalculator.xpRequiredForLevel(1), 0);
      expect(XpCalculator.xpRequiredForLevel(2), 100);
      expect(XpCalculator.xpRequiredForLevel(3), 300);
      expect(XpCalculator.xpRequiredForLevel(4), 600);
      expect(XpCalculator.xpRequiredForLevel(5), 1000);
      expect(XpCalculator.xpRequiredForLevel(10), 4500);
    });

    test('levelForXp handles boundaries and negative values safely', () {
      expect(XpCalculator.levelForXp(-50), 1);
      expect(XpCalculator.levelForXp(0), 1);
      expect(XpCalculator.levelForXp(99), 1);
      expect(XpCalculator.levelForXp(100), 2);
      expect(XpCalculator.levelForXp(299), 2);
      expect(XpCalculator.levelForXp(300), 3);
      expect(XpCalculator.levelForXp(600), 4);
      expect(XpCalculator.levelForXp(999), 4);
      expect(XpCalculator.levelForXp(1000), 5);
    });

    test('progressForXp calculates exact XP within current level and ratio', () {
      final atZero = XpCalculator.progressForXp(0);
      expect(atZero.level, 1);
      expect(atZero.currentLevelMinXp, 0);
      expect(atZero.nextLevelMinXp, 100);
      expect(atZero.xpIntoLevel, 0);
      expect(atZero.xpNeededForNextLevel, 100);
      expect(atZero.progress, closeTo(0.0, 0.0001));
      expect(atZero.title, 'Novice Wanderer');

      final midLevel2 = XpCalculator.progressForXp(200);
      expect(midLevel2.level, 2);
      expect(midLevel2.currentLevelMinXp, 100);
      expect(midLevel2.nextLevelMinXp, 300);
      expect(midLevel2.xpIntoLevel, 100);
      expect(midLevel2.xpNeededForNextLevel, 200);
      expect(midLevel2.progress, closeTo(0.5, 0.0001));

      final high = XpCalculator.progressForXp(12000);
      expect(high.level, greaterThanOrEqualTo(16));
      expect(high.title, 'Keeper of Cairo');
      expect(high.progress, inInclusiveRange(0.0, 1.0));
    });

    test('didLevelUp detects level transitions accurately', () {
      expect(XpCalculator.didLevelUp(50, 99), isFalse);
      expect(XpCalculator.didLevelUp(90, 100), isTrue);
      expect(XpCalculator.didLevelUp(100, 100), isFalse);
      expect(XpCalculator.didLevelUp(250, 700), isTrue);
    });

    test('clampAwardAmount guards non-positive and excessive amounts', () {
      expect(XpCalculator.clampAwardAmount(-20), 0);
      expect(XpCalculator.clampAwardAmount(0), 0);
      expect(XpCalculator.clampAwardAmount(75), 75);
      expect(XpCalculator.clampAwardAmount(50000), XpCalculator.maxSingleAward);
    });

    test('titleForLevel covers all explorer tiers', () {
      expect(XpCalculator.titleForLevel(1), 'Novice Wanderer');
      expect(XpCalculator.titleForLevel(3), 'Alleyway Scout');
      expect(XpCalculator.titleForLevel(6), 'Cairo Chronicler');
      expect(XpCalculator.titleForLevel(9), 'Nile Wayfarer');
      expect(XpCalculator.titleForLevel(13), 'Mamluk Scholar');
      expect(XpCalculator.titleForLevel(20), 'Keeper of Cairo');
    });
  });

  group('StreakCalculator', () {
    final today = DateTime(2026, 12, 3, 14, 30);
    final yesterday = DateTime(2026, 12, 2, 23, 55);
    final twoDaysAgo = DateTime(2026, 12, 1, 9, 0);

    test('first-ever check-in starts streak at 1', () {
      final res = StreakCalculator.evaluateCheckIn(
        currentStreak: 0,
        longestStreak: 0,
        lastActiveDate: null,
        now: today,
      );
      expect(res.newStreak, 1);
      expect(res.newLongestStreak, 1);
      expect(res.alreadyCheckedInToday, isFalse);
      expect(res.wasReset, isFalse);
      expect(res.milestoneReached, isNull);
    });

    test('check-in on consecutive day increments streak and detects milestone', () {
      final res = StreakCalculator.evaluateCheckIn(
        currentStreak: 2,
        longestStreak: 2,
        lastActiveDate: yesterday,
        now: today,
      );
      expect(res.newStreak, 3);
      expect(res.newLongestStreak, 3);
      expect(res.alreadyCheckedInToday, isFalse);
      expect(res.wasReset, isFalse);
      expect(res.milestoneReached, 3);
    });

    test('same-day check-in is idempotent and does not increment or re-trigger milestone', () {
      final res = StreakCalculator.evaluateCheckIn(
        currentStreak: 7,
        longestStreak: 7,
        lastActiveDate: DateTime(2026, 12, 3, 8, 0),
        now: today,
      );
      expect(res.newStreak, 7);
      expect(res.newLongestStreak, 7);
      expect(res.alreadyCheckedInToday, isTrue);
      expect(res.milestoneReached, isNull);
    });

    test('missed day resets current streak to 1 while preserving longest streak', () {
      final res = StreakCalculator.evaluateCheckIn(
        currentStreak: 10,
        longestStreak: 15,
        lastActiveDate: twoDaysAgo,
        now: today,
      );
      expect(res.newStreak, 1);
      expect(res.newLongestStreak, 15);
      expect(res.wasReset, isTrue);
      expect(res.milestoneReached, isNull);
    });

    test('isStreakAtRisk and isStreakBroken reflect gap from lastActiveDate', () {
      expect(
        StreakCalculator.isStreakAtRisk(
          currentStreak: 4,
          lastActiveDate: yesterday,
          now: today,
        ),
        isTrue,
      );
      expect(
        StreakCalculator.isStreakAtRisk(
          currentStreak: 4,
          lastActiveDate: today,
          now: today,
        ),
        isFalse,
      );
      expect(
        StreakCalculator.isStreakBroken(
          currentStreak: 4,
          lastActiveDate: twoDaysAgo,
          now: today,
        ),
        isTrue,
      );
    });

    test('nextMilestone returns the next upcoming milestone', () {
      expect(StreakCalculator.nextMilestone(0), 3);
      expect(StreakCalculator.nextMilestone(3), 7);
      expect(StreakCalculator.nextMilestone(7), 14);
      expect(StreakCalculator.nextMilestone(30), 60);
      expect(StreakCalculator.nextMilestone(100), isNull);
    });

    test('lastSevenDays produces 7 chronological days ending today', () {
      final days = StreakCalculator.lastSevenDays(
        now: today,
        activeDates: {yesterday, today},
      );
      expect(days, hasLength(7));
      expect(days.last.isToday, isTrue);
      expect(days.last.isActive, isTrue);
      expect(days[5].isActive, isTrue);
      expect(days[4].isActive, isFalse);
    });
  });
}

