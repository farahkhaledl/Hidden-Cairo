import 'dart:math' as math;

import '../models/gamification/xp_progress.dart';

/// Pure XP and level-progression engine for Hidden Cairo (Member 5).
///
/// The curve is `xpRequiredForLevel(L) = 50 * (L - 1) * L`:
/// - Level 1: 0 XP (+100 XP to reach Level 2)
/// - Level 2: 100 XP (+200 XP to reach Level 3)
/// - Level 3: 300 XP (+300 XP to reach Level 4)
/// - Level 4: 600 XP (+400 XP to reach Level 5)
/// - Level 5: 1000 XP
///
/// The exact same formula is mirrored in Postgres (`public.hc_level_for_xp`)
/// so client previews and server-authoritative level calculations never drift.
abstract final class XpCalculator {
  /// Defensive cap for a single XP award call.
  static const int maxSingleAward = 10000;

  /// Cumulative XP needed to reach [level] (1-indexed).
  static int xpRequiredForLevel(int level) {
    if (level <= 1) return 0;
    return 50 * (level - 1) * level;
  }

  /// Derives the 1-indexed explorer level for [totalXp].
  static int levelForXp(int totalXp) {
    if (totalXp <= 0) return 1;
    // Inverse of 50 * (L - 1) * L <= totalXp:
    // L = floor((1 + sqrt(1 + 4 * totalXp / 50)) / 2)
    final approx = ((1 + math.sqrt(1 + (4 * totalXp) / 50)) / 2).floor();
    var level = math.max(1, approx);
    while (xpRequiredForLevel(level + 1) <= totalXp) {
      level++;
    }
    while (level > 1 && xpRequiredForLevel(level) > totalXp) {
      level--;
    }
    return level;
  }

  /// Cairo-themed explorer rank title for [level].
  static String titleForLevel(int level) {
    if (level <= 2) return 'Novice Wanderer';
    if (level <= 4) return 'Alleyway Scout';
    if (level <= 7) return 'Cairo Chronicler';
    if (level <= 11) return 'Nile Wayfarer';
    if (level <= 15) return 'Mamluk Scholar';
    return 'Keeper of Cairo';
  }

  /// Full level breakdown and progress bar ratio for [totalXp].
  static LevelInfo progressForXp(int totalXp) {
    final safeXp = math.max(0, totalXp);
    final level = levelForXp(safeXp);
    final minXp = xpRequiredForLevel(level);
    final nextXp = xpRequiredForLevel(level + 1);
    final span = math.max(1, nextXp - minXp);
    final into = safeXp - minXp;
    return LevelInfo(
      level: level,
      title: titleForLevel(level),
      totalXp: safeXp,
      currentLevelMinXp: minXp,
      nextLevelMinXp: nextXp,
      xpIntoLevel: into,
      xpNeededForNextLevel: span,
      progress: (into / span).clamp(0.0, 1.0),
    );
  }

  /// Returns `true` when [newXp] crosses into a higher level than [previousXp].
  static bool didLevelUp(int previousXp, int newXp) =>
      levelForXp(newXp) > levelForXp(previousXp);

  /// Clamps an XP award into `[0, maxSingleAward]`.
  static int clampAwardAmount(int amount) {
    if (amount <= 0) return 0;
    return math.min(amount, maxSingleAward);
  }
}

