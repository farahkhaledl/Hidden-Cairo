# Hidden Cairo — Member 5 (Gamification & Social) Integration Guide

> **For Teammates & AI Coding Assistants:**
> This document is the single source of truth for **Member 5 — Gamification & Social**. If you (or an AI assistant helping Members 1–4) need to integrate with XP, levels, achievements, badges, leaderboards, daily challenges, streaks, or notifications, read this file first.

---

## 0. AI Assistant Quick-Context Summary

```yaml
module: Member 5 — Gamification & Social
architecture: MVC (View -> Controller -> Repository -> SupabaseService -> Supabase)
state_provider: GamificationScope (lib/controllers/gamification_scope.dart)
build_context_getters:
  - context.gamification            # GamificationController (XP, levels, achievements, badges, challenges, streaks)
  - context.leaderboard             # LeaderboardController (weekly & all-time rankings)
  - context.notifications           # NotificationController (feed, unreadCount, markAsRead, markAllAsRead, dismiss)
  - context.unreadNotificationCount # int (safe even when GamificationScope is absent)
primary_integration_method: |
  await context.gamification.trackEvent(GamificationEvent.<factory>(...));
profile_integration: Automatic via ProfileExtensions (lib/views/gamification/gamification_profile_extensions.dart)
drop_in_appbar_widget: const NotificationBellButton() (lib/views/gamification/widgets/notification_bell_button.dart)
supabase_migration: supabase/migrations/20261203120000_member5_gamification_social.sql
security_rule: NEVER write directly to user_gamification, xp_transactions, user_achievements, user_badges, or user_daily_challenges from the client. Always call GamificationController methods (which invoke SECURITY DEFINER RPCs).
```

---

## 1. MVC File Map

### Models (`lib/models/gamification/`)
| File | Key Types | Purpose |
|---|---|---|
| `xp_progress.dart` | `XpSource`, `LevelInfo`, `XpTransaction`, `XpSummary` | User XP/level summary, level progress math snapshot, and XP audit log entries |
| `achievement.dart` | `AchievementCategory`, `Achievement`, `UserAchievement` | Achievement catalog definition and per-user progress/unlock state |
| `badge.dart` | `BadgeTier`, `GamificationBadge`, `UserBadge` | Badge tiers (`bronze`, `silver`, `gold`, `royal`), ownership, and profile pin state (`GamificationBadge` avoids colliding with Flutter Material's `Badge`) |
| `leaderboard_entry.dart` | `LeaderboardPeriod`, `LeaderboardEntry` | Weekly / All-Time ranked explorer row (privacy-safe: `@username` or `'Explorer'` + `avatarPath`) |
| `daily_challenge.dart` | `DailyChallengeType`, `DailyChallenge`, `UserDailyChallenge` | Today's missions, progress tracking, and `canClaim` / `isClaimed` status |
| `streak_info.dart` | `StreakDayStatus`, `StreakInfo` | Current & longest streak, at-risk detection, next milestone, and 7-day calendar strip |
| `app_notification.dart` | `NotificationType`, `AppNotification` | In-app notification model (level-up, achievement, badge, streak, challenge, system) |
| `gamification_event.dart` | `GamificationEventType`, `GamificationEvent` | Structured cross-module event factories for Members 2, 3, and 4 |

### Services (`lib/services/`)
| File | Purpose |
|---|---|
| `xp_calculator.dart` | Pure XP-to-level formula (`50 * (L - 1) * L`), rank titles, level-up detection, award clamping |
| `streak_calculator.dart` | Pure check-in evaluation, same-day idempotency, missed-day reset, milestone list (`[3, 7, 14, 30, 60, 100]`), 7-day rolling window |

### Repositories (`lib/repositories/`)
| File | Interface & Implementation |
|---|---|
| `gamification_repository.dart` | `GamificationRepository` / `SupabaseGamificationRepository` |
| `leaderboard_repository.dart` | `LeaderboardRepository` / `SupabaseLeaderboardRepository` |
| `notification_repository.dart` | `NotificationRepository` / `SupabaseNotificationRepository` |
| `sandbox_gamification_store.dart` | In-memory `SandboxGamificationStore` + `Switchable*Repository` wrappers used by tests and `TestingHomeScreen` |

### Controllers & Scope (`lib/controllers/`)
| File | Purpose |
|---|---|
| `gamification_controller.dart` | `ChangeNotifier` managing XP, levels, achievements, badges, daily challenges, streaks, and `trackEvent(...)` |
| `leaderboard_controller.dart` | `ChangeNotifier` managing Weekly/All-Time rankings and resolving signed avatar URLs via Member 1's `AvatarStorageService` |
| `notification_controller.dart` | `ChangeNotifier` managing notifications, `unreadCount`, optimistic `markAsRead`, `markAllAsRead`, and `dismiss` |
| `gamification_scope.dart` | `InheritedNotifier` + `BuildContext` extension (`context.gamification`, `context.leaderboard`, `context.notifications`, `context.unreadNotificationCount`) |

### Views (`lib/views/gamification/`)
| File | Page / Role | Route Constant |
|---|---|---|
| `explorer_dashboard_screen.dart` | Page 1: Explorer Dashboard | `AppRoutes.explorerDashboard` (`/gamification/dashboard`) |
| `xp_level_progress_screen.dart` | Page 2: XP & Level Progress | `AppRoutes.xpLevelProgress` (`/gamification/xp`) |
| `achievements_screen.dart` | Page 3: Achievements | `AppRoutes.achievements` (`/gamification/achievements`) |
| `badges_screen.dart` | Page 4: Badges | `AppRoutes.badges` (`/gamification/badges`) |
| `leaderboard_screen.dart` | Page 5: Leaderboard | `AppRoutes.leaderboard` (`/gamification/leaderboard`) |
| `daily_challenges_screen.dart` | Page 6: Daily Challenges | `AppRoutes.dailyChallenges` (`/gamification/challenges`) |
| `streaks_screen.dart` | Page 7: Streaks | `AppRoutes.streaks` (`/gamification/streaks`) |
| `notifications_screen.dart` | Page 8: Notifications | `AppRoutes.notifications` (`/gamification/notifications`) |
| `gamification_routes.dart` | Registers all 8 protected routes with `AppRouter` | Called in `lib/app.dart` |
| `gamification_profile_extensions.dart` | Injects Level/XP card (`ProfileSlot.header`) & stat tiles (`ProfileSlot.stats`) into Member 1's `ProfileScreen` | Called in `lib/app.dart` |
| `widgets/*.dart` | `LevelProgressCard`, `BadgeTile`, `AchievementCard`, `StreakFlameCard`, `LeaderboardPodium`, `NotificationBellButton`, `GamificationVisuals` | Reusable components |

---

## 2. Copy-Paste Integration Recipes for Teammates

### For Member 1 (Authentication & User Profile)
**No manual edits required.**
- `registerGamificationProfileExtensions()` is called in `lib/app.dart` and plugs into `ProfileSlot.header` and `ProfileSlot.stats` automatically.
- `get_leaderboard` follows Member 1's exact privacy contract from `get_public_profiles`: it never exposes `email` or `full_name` — only `@username` (or `'Explorer'`) and `avatar_path`.
- All Member 5 tables reference `auth.users(id) on delete cascade`, so `delete_own_account()` cleans up Member 5 rows automatically.

### For Member 2 (Home, Exploration & Map)
1. **Replace `TestingHomeScreen` with your real Home shell** in `lib/app.dart`:
   ```dart
   // In lib/app.dart:
   home: AuthGate(signedInBuilder: (_) => const YourHomeShell()),
   ```
   *(Keep `GamificationScope`, `registerGamificationRoutes()`, and `registerGamificationProfileExtensions()` intact in `app.dart`!)*

2. **Add the Notification Bell to your Home `AppBar`:**
   ```dart
   import 'package:hidden_cairo/views/gamification/widgets/notification_bell_button.dart';

   AppBar(
     title: const Text('Hidden Cairo'),
     actions: const [NotificationBellButton()],
   )
   ```

3. **Navigate to any Member 5 page from your Home/BottomNav:**
   ```dart
   Navigator.of(context).pushNamed(AppRoutes.explorerDashboard);
   // Or directly to:
   // AppRoutes.xpLevelProgress, AppRoutes.achievements, AppRoutes.badges,
   // AppRoutes.leaderboard, AppRoutes.dailyChallenges, AppRoutes.streaks,
   // AppRoutes.notifications
   ```

4. **Award XP & track progress when a user discovers a historical landmark:**
   ```dart
   import 'package:hidden_cairo/controllers/gamification_scope.dart';
   import 'package:hidden_cairo/models/gamification/gamification_event.dart';

   await context.gamification.trackEvent(
     GamificationEvent.landmarkDiscovered(
       landmarkId: landmark.id,
       landmarkName: landmark.name,
     ),
   );
   ```
   This single call automatically:
   - Awards **+50 XP** (idempotent per `landmark.id`, so revisiting doesn't double-award)
   - Recalculates level & emits a **Level Up** notification if crossed
   - Increments the `first_footsteps` achievement & unlocks the `muizz_walker` badge at target
   - Advances any active `discover_landmarks` daily challenge
   - Refreshes the leaderboard and notification badge count

### For Member 3 (Quests & Challenges)
1. **When a quest finishes:**
   ```dart
   await context.gamification.trackEvent(
     GamificationEvent.questCompleted(
       questId: quest.id,
       questTitle: quest.title,
       xpAmount: 150, // optional override (default 150)
     ),
   );
   ```
2. **When a photo challenge is verified/submitted:**
   ```dart
   await context.gamification.trackEvent(
     GamificationEvent.photoChallengeSubmitted(
       challengeId: challenge.id,
       title: challenge.title,
     ),
   );
   ```
3. **For custom quiz/clue XP awards:**
   ```dart
   await context.gamification.awardXp(
     amount: 30,
     source: XpSource.questCompletion,
     referenceId: 'quiz:${quiz.id}',
     description: 'Answered ${quiz.title} correctly',
   );
   ```

### For Member 4 (Historical Content & Collection)
**When a historical story is unlocked:**
```dart
await context.gamification.trackEvent(
  GamificationEvent.storyUnlocked(
    storyId: story.id,
    storyTitle: story.title,
  ),
);
```

---

## 3. Game Rules Reference

### XP & Level Curve
- Formula (identical in Dart `XpCalculator` and SQL `public.hc_level_for_xp`):
  - `xpRequiredForLevel(L) = 50 * (L - 1) * L`
  - Level 1: `0 XP`, Level 2: `100 XP`, Level 3: `300 XP`, Level 4: `600 XP`, Level 5: `1000 XP`
- Rank titles:
  - Lv 1–2: `Novice Wanderer`
  - Lv 3–4: `Alleyway Scout`
  - Lv 5–7: `Cairo Chronicler`
  - Lv 8–11: `Nile Wayfarer`
  - Lv 12–15: `Mamluk Scholar`
  - Lv 16+: `Keeper of Cairo`

### Starter Achievements & Linked Badges
| Achievement Code | Target | XP Reward | Linked Badge Code | Badge Tier |
|---|---:|---:|---|---|
| `first_footsteps` | 3 landmarks | +100 XP | `muizz_walker` | Bronze |
| `quest_seeker` | 2 quests | +150 XP | `citadel_solver` | Silver |
| `lens_of_cairo` | 3 photos | +120 XP | `sphinx_eye` | Gold |
| `story_keeper` | 4 stories | +120 XP | `nile_scribe` | Silver |
| `week_wanderer` | 7-day streak | +200 XP | `eternal_flame` | Gold |
| `social_trailhead` | Level 5 | +250 XP | `cairo_keeper` | Royal |

### Streak Milestones
`[3, 7, 14, 30, 60, 100]` days. Daily check-in awards **+15 XP** once per calendar day; hitting a milestone awards `days * 10 XP` plus a `streak_milestone` notification.

---

## 4. Supabase Setup (One-Time Migration)

1. Ensure Member 1's migration (`supabase/migrations/20261129120000_member1_auth_profiles.sql`) has been applied first.
2. Open your Supabase Dashboard → **SQL Editor** → paste and run:
   - `supabase/migrations/20261203120000_member5_gamification_social.sql`
3. *(Optional)* Verify RLS & privilege rules by running:
   - `supabase/tests/member5_security_test.sql` (runs inside `begin; ... rollback;` so it leaves zero test data behind).

---

## 5. Manual & Automated Testing

### Manual Testing on Your Phone (`TestingHomeScreen`)
1. Run `flutter run --dart-define-from-file=.env` (or press `R` to Hot Restart).
2. Log in → you land on **Testing Home**.
3. Use the **Local Sandbox Mode** switch to test all 8 screens immediately with seeded peers, achievements, badges, challenges, and notifications (or keep **Live Supabase Mode** on after applying the SQL migration).
4. Use the **Manual Test Simulator** chips (`+50 XP Landmark`, `+150 XP Quest`, `+75 XP Photo`, `+40 XP Story`, `Daily Check-In`, `Test Notification`) to verify XP gains, level-ups, achievement/badge unlocks, claimable daily challenges, streaks, and unread notifications live.

### Automated Test Suite
```powershell
# All Member 5 unit tests
flutter test test/unit/xp_streak_calculator_test.dart test/unit/gamification_models_test.dart test/unit/gamification_controllers_test.dart

# All Member 5 widget tests
flutter test test/widget/gamification_dashboard_xp_test.dart test/widget/gamification_achievements_badges_test.dart test/widget/gamification_social_engagement_test.dart

# Member 5 end-to-end journey test
flutter test integration_test/gamification_journey_test.dart

# Static analysis
flutter analyze lib
```

