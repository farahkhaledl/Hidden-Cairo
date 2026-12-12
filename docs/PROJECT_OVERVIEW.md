# Hidden Cairo: Project Overview

Hidden Cairo is a Flutter app that turns exploring Historic Cairo into a game. Users browse seven real landmarks on an illustrated map, read curated historical facts, check in at landmarks, answer riddles, save favorites, and earn XP, levels, achievements, badges, streaks and monthly-challenge rewards. Supabase (Auth, Postgres, Storage) is the backend.

This document describes the code as it is on `main`. For deeper detail on the gamification module, see [MEMBER5_GAMIFICATION_GUIDE.md](MEMBER5_GAMIFICATION_GUIDE.md). Parts of that guide still describe "daily challenges", which have since become monthly challenges.

---

## 1. Status at a glance

| Area | Owner | State |
|---|---|---|
| Authentication & profile | Member 1 | Implemented: screens, Supabase migration, security tests |
| Exploration & map | Member 2 | Implemented, with static data for 7 landmarks; favorites are in memory only |
| Quests & photo challenges | Member 3 | Implemented: 7 screens, 8 quests across all 7 areas, Supabase migration, tests |
| Historical content / collection | Member 4 | Implemented: 7 screens, Supabase migration (`20261213120000_member4_collection.sql`), security test, tests |
| Gamification & social | Member 5 | Implemented: 8 screens, Supabase migration, sandbox mode, security tests |

---

## 2. Tech stack

- **Flutter** `>=3.29.0`, **Dart** `^3.7.0` (null safety)
- **supabase_flutter** `^2.10.0`: auth, database, storage
- **flutter_secure_storage** `^9.2.4`: keeps the Supabase session in Keychain/Keystore
- **image_picker** `^1.1.2`: profile photos
- Bundled fonts (SIL OFL): **Cinzel**, **Cormorant Garamond**, **Manrope**
- Dark theme only (`HcTheme.dark()`), with a plum, gold and ivory palette (`lib/core/theme/hc_colors.dart`)

No state-management package is used. State lives in `ChangeNotifier` controllers exposed through `InheritedNotifier` scopes.

---

## 3. Getting started

1. Copy the environment template and fill in your Supabase project values:
   ```bash
   cp .env.example .env
   ```
   | Variable | Required | Notes |
   |---|---|---|
   | `SUPABASE_URL` | yes | `https://<ref>.supabase.co` |
   | `SUPABASE_PUBLISHABLE_KEY` | yes | The **publishable (anon)** key only |
   | `AUTH_REDIRECT_URL` | no | Defaults to `io.hiddencairo.app://auth-callback` |

   `SupabaseConfig.validate()` stops the app at startup if values are missing, or if a service-role or secret key (`sb_secret_…`, or a JWT with `role: service_role`) is supplied by mistake.

2. Apply the database migrations, in order, to a **non-production** project first:
   ```bash
   supabase db push
   ```
   You can also paste each file from `supabase/migrations/` into the SQL editor. Both files are idempotent.

3. In Supabase → Authentication → URL Configuration, add `AUTH_REDIRECT_URL` to the Redirect URLs.

4. Install dependencies and run:
   ```bash
   flutter pub get
   flutter run --dart-define-from-file=.env
   ```

   If VS Code shows red files with error counts right after cloning, the packages haven't been downloaded yet. Run `flutter pub get`, then reload the window.

> **Platform folders:** the repo contains only `web/`. Run `flutter create .` to generate `android/` and `ios/`. Then register the `io.hiddencairo.app` deep-link scheme in `AndroidManifest.xml` and `Info.plist`, so email-confirmation and password-reset links open the app.

---

## 4. Architecture

The app follows an MVC-style layering:

```
View  →  Controller (ChangeNotifier)  →  Repository  →  SupabaseService  →  Supabase
             ▲                                │
             └──── Models / AppException ◄────┘
```

- **Views** read state with `BuildContext` getters such as `context.gamification`, and never call Supabase directly.
- **Controllers** hold state, deduplicate in-flight calls, and translate errors.
- **Repositories** are abstract interfaces with a Supabase implementation, so tests can swap in fakes.
- **Services** are thin wrappers (auth, storage, image picker, secure session) plus pure calculators.
- **Errors** are normalized to `AppException` subtypes (`lib/core/errors/`). `supabase_error_mapper.dart` turns Postgres and Auth errors into friendly messages.

### Startup (`lib/main.dart` → `lib/app.dart`)

1. `ErrorHandler.runGuarded` and the global error handlers are installed.
2. `SupabaseService.instance.initialize()` validates the config and starts Supabase with secure session storage.
3. `HiddenCairoApp` registers the routes for each module and builds the controllers:
   `AuthController` → `ProfileController`, `NotificationController`, `LeaderboardController`, `GamificationController`.
   Every controller can be injected through the constructor, for tests.
4. Widget tree: `AuthScope` → `GamificationScope` → `MaterialApp`.
5. `home:` is `AuthGate`. It shows Login when signed out and `ExploreShell` when signed in.

After any gamification change, `GamificationController.onDataMutated` reloads notifications and the leaderboard.

### Routing (`lib/core/routing/`)

- `AppRoutes` holds every route name.
- Each module calls `AppRouter.register(name, builder)` once at startup.
- Routes are **protected by default**. A signed-out user who opens one is sent to Login, and the requested route is stored with `rememberPendingRoute`. After login the user continues to that route.
- Transitions use `HcPageRoute`, which respects the user's reduce-motion setting.

### Extension points between modules

- **`ProfileExtensions`** (`lib/views/profile/profile_extensions.dart`): other modules add widgets to the Profile screen through the `header`, `stats` and `sections` slots without editing Member 1's code. Member 5 uses this for the Level/XP card and stat tiles.
- **`GamificationEvent`** (`lib/models/gamification/gamification_event.dart`): one call awards XP, advances achievements and monthly challenges, and creates notifications:
  ```dart
  await context.gamification.trackEvent(
    GamificationEvent.questCompleted(questId: id, questTitle: title),
  );
  ```
- **`NotificationBellButton`**: an app-bar widget that shows the unread count.

---

## 5. Folder map

```
lib/
├── main.dart, app.dart
├── config/            SupabaseConfig, AuthConfig (env-driven, String.fromEnvironment)
├── models/            UserProfile, Location, AuthEvent, gamification/*
├── controllers/       Auth, Profile, Favorites, Gamification, Leaderboard, Notification + scopes
├── repositories/      Profile, Gamification, Leaderboard, Notification, SandboxGamificationStore
├── services/          Auth, AvatarStorage, ImagePicker, SecureSessionStorage, Supabase,
│                      XpCalculator, StreakCalculator (pure, unit-tested)
├── core/
│   ├── constants/     cairo_locations.dart (7 landmarks + map coords), cairo_landmark_quests.dart (riddles)
│   ├── errors/        AppException, ErrorHandler, Supabase error mapper
│   ├── routing/       AppRoutes, AppRouter
│   ├── theme/         HcColors, HcTypography, HcMotion, HcTheme
│   ├── utils/         validators, password strength, image validator, date format
│   └── widgets/       HcButton, HcTextField, surfaces, CairoBackdrop, PyramidEmblem3D, WingedAvatar…
└── views/
    ├── auth/          login, register, forgot/reset password, AuthGate
    ├── explore/       shell, map, categories, nearby, filter, search, location details
    ├── gamification/  8 screens + widgets
    ├── profile/       profile, edit profile, extensions
    ├── settings/      settings + change email/password, delete account sheets
    └── home/          TestingHomeScreen (manual QA hub)
supabase/
├── migrations/        member1_auth_profiles.sql, member5_gamification_social.sql
└── tests/             member1_security_test.sql, member5_security_test.sql
test/                  unit/, widget/, performance/, helpers/
integration_test/      auth_profile_journey_test.dart, gamification_journey_test.dart
```

---

## 6. Features by module

### 6.1 Authentication & profile (Member 1)

**Screens:** Login, Register, Forgot Password, Reset Password, Profile, Edit Profile, Settings.

- Email/password sign-up with email confirmation and a resend option. Password reset works through a deep link.
- A live password-strength meter (a guide only; the hard rules live in `validators.dart`).
- Settings lets users change email, change password (re-entering the current one), toggle reduce motion, sign out, and delete their account.
- Account deletion re-checks the password, deletes the user's storage files, then calls the `delete_own_account()` RPC, which cascades to every table.
- Profile photos come from the camera or gallery. They are downscaled on the device and checked by **file content (magic bytes)**, not by file name. They upload to the private `avatars` bucket at `<uid>/<epoch-ms>.<ext>` and are shown through 1-hour signed URLs.
- `AuthController` deduplicates concurrent calls per action (`isBusy(key)`).

### 6.2 Exploration & map (Member 2)

**Shell:** `ExploreShell` has four tabs: **Explore map**, **Quests** (Member 3, shown when `QuestScope` is mounted), **Explorer Dashboard** and **Profile**.

**Screens:** Explore Map (the home tab), Categories, Nearby, Filter, Search, Location Details.

- The map is the illustrated image `assets/images/hidden_cairo_map.png`, with tappable gold markers placed by normalized (0–1) coordinates.
- Landmark data is static, in `CairoLocations.all`:

  | ID | Name | Category |
  |---|---|---|
  | `sultan_hassan_mosque` | Sultan Hassan Mosque | Architectural |
  | `saladin_citadel` | Saladin Citadel | Historical |
  | `al_muizz_street` | Al-Muizz Street | Cultural |
  | `bab_zuweila` | Bab Zuweila | Historical |
  | `al_azhar_mosque` | Al-Azhar Mosque | Religious |
  | `mosque_of_ibn_tulun` | Mosque of Ibn Tulun | Hidden Gems |
  | `al_rifai_mosque` | Al-Rifa'i Mosque | Religious |

  The categories are Historical, Cultural, Religious, Architectural and Hidden Gems.
- The Nearby screen shows the curated list. It does **not** use GPS.
- `FavoritesController` is a singleton that keeps favorites **in memory**, so they are lost when the app restarts.
- On Location Details, users can check in (+75 XP), answer a three-option riddle (+100 XP) and favorite the landmark (+25 XP the first time). The rewards go through `GamificationController`.

### 6.3 Quests & challenges (Member 3)

**Gameplay direction:** a historical treasure hunt, not a history exam. Steps are visual and tap-based; nothing is typed. Each step ends by revealing one short verified fact ("Discovery unlocked").

**Screens:** Quest List, Quest Details (mission briefing), Clue (one-line visual mission card with a tap-to-reveal hint), Quiz Challenge (shown as "Quick Choice"), Photo Challenge (Photo Hunt), Challenge Completion, Quest Results. One extra reusable host, `ChallengePlayScreen` (`/quests/play`), renders the other mechanics (`lib/views/quests/`, routes under `/quests*`).

**Mechanics** (`QuestChallengeType`; renderers in `widgets/challenge_renderers.dart`):

| Mechanic | Interaction |
|---|---|
| Spot the Detail | A close-up is cropped from a landmark picture; tap where it appears. After 3 misses a faint frame nudges you. |
| Match the Pairs | Tap a card, then its partner. 3–4 pairs. |
| Find the Clue | Pick the landmark picture that answers a short riddle. Names stay hidden until a card is ruled out. |
| Put It in Order | Tap 3–4 verified events in order. A wrong order says how many were in place. |
| Map Hunt | Find a pin on Member 2's illustrated map (`CairoLocations.mapPositions`). This is not live GPS; the app has none. |
| Quick Choice | One question with 2–3 options. At most one per quest. |
| Photo Hunt | Camera or gallery, preview, retake, optional field note (Form + validator), submit for review. |

**Entry points:** the **Quests** tab, and the **Open Quest** button on Member 2's Location Details, which opens `/quests` filtered to that landmark.

**Flow:** List → Details → Start/Continue → Clue → Play / Quick Choice / Photo → Challenge Completion → next step's Clue … → Results. Flow screens replace each other, so Back always returns to Details with progress saved. "Continue" resumes exactly where the explorer stopped (`QuestNav.currentRoute`).

**Content** (`lib/core/constants/cairo_quests.dart`): 7 quests, one per area, each with 3 steps: The Architect's Eye (Sultan Hassan), Secrets Behind the Walls (Citadel), The Street of Stories (Al-Muizz), The Gatekeeper's Riddle (Bab Zuweila, unlocks after Al-Muizz), A Place of Learning (Al-Azhar), Patterns and Perspectives (Ibn Tulun) and Echoes in Stone (Al-Rifa'i). 18 of 21 steps are non-quiz. Facts are read by index (`QuestStep.factIndex`) from each landmark's curated `historicalFacts`. Spot-the-Detail areas are rectangles on the bundled illustrations; re-check them if an image changes. Quest ids are unchanged from the first version, so XP already awarded is never awarded again.

**Rules** (`QuestController`):
- Locked quests can't start, and a step completes only after its challenge is validated.
- A quest completes only when every step is done.
- Every answer goes through `QuestController.submitChallenge`, which grades it with the challenge's own `check()`. Malformed answers are rejected and change nothing. Wrong answers can be retried with no penalty. A solved step is never graded again.
- XP is requested once per quest through `GamificationController.trackEvent(GamificationEvent.questCompleted(...))`. Member 5's `award_xp` ignores a repeated `quest:<id>`, so retries can't double-award. If the reward fails (for example offline), the quest stays complete and Results offers **Retry reward**.
- Double taps share one in-flight operation.
- Photos are validated by content, uploaded to the private `quest-photos` bucket and marked **pending review**. That lets the quest continue, but the photo is never shown as verified. No separate photo XP is granted.

**Integration points:**
- `context.quests` / `QuestScope.read(context)` read quest state.
- `QuestController.addCompletionListener((QuestCompletion c) { ... })` fires once per finished quest, with the location id, completion time and photo paths. It's intended for Member 4's collection.
- `Navigator.pushNamed(AppRoutes.quests, arguments: location)` opens one area's quests.

### 6.4 Gamification & social (Member 5)

**Screens** (all under `/gamification/*`): Explorer Dashboard, XP & Level Progress, Achievements, Badges, Leaderboard, Monthly Challenges, Streaks, Notifications.

- **Levels:** reaching level `L` takes `50 · (L−1) · L` XP in total (100, 300, 600, 1000…). The formula exists in both `XpCalculator` and the SQL function `hc_level_for_xp`, which must stay in sync. Rank titles go from *Novice Wanderer*, through *Alleyway Scout*, *Cairo Chronicler*, *Nile Wayfarer* and *Mamluk Scholar*, to *Keeper of Cairo*. A single award is capped at 10,000 XP.
- **Streaks:** one check-in per calendar day. Milestones are 3, 7, 14, 30, 60 and 100 days. The Streaks screen shows a 7-day strip and an "at risk" state.
- **Achievements:** seeded codes include `first_footsteps`, `trail_of_three`, `sacred_sanctuaries`, `conqueror_of_seven`, `chronicles_scholar`, `grand_historian`, `cairo_curator` and `lens_of_cairo`, plus landmark-specific ones.
- **Badges:** tiers are bronze, silver, gold and royal. A user can pin one earned badge to their profile.
- **Monthly challenges:** progress advances automatically through events. The user claims the XP once the target is reached.
- **Leaderboard:** weekly and all-time rankings. Each entry shows only the `@username` (or "Explorer") and the avatar.
- **Notifications:** in-app only, with no push. Types are level-up, achievement, badge, streak, challenge and system. Users can mark one as read, mark all as read, or dismiss one; marking as read updates the screen before the server confirms.

**Event catalogue (`GamificationEvent`):**

| Factory | Default XP | Emitted by |
|---|---|---|
| `landmarkDiscovered` | 75 | Explore (check-in) |
| `landmarkRiddleSolved` | 100 | Explore (riddle) |
| `landmarkFavorited` | 25 | Explore (favorite) |
| `questCompleted` | 150 | Member 3 (future) |
| `photoChallengeSubmitted` | 75 | Member 3 (future) |
| `storyUnlocked` | 40 | Member 4 (future) |

The database ignores repeat awards for the same event: a unique index on each XP transaction's `reference_id` (for example `landmark:<id>`) prevents double-counting.

**Live vs. sandbox mode:** every gamification repository is wrapped in a `Switchable*Repository`, controlled by a `GamificationDataModeHolder`. **TestingHomeScreen** opens from the flask icon on the Explorer Dashboard. It can switch to an in-memory `SandboxGamificationStore` and fire simulated events for manual QA. The app starts in `live` mode.

---

## 7. Database & security

| Migration | Creates |
|---|---|
| `20261129120000_member1_auth_profiles.sql` | `profiles` table (1:1 with `auth.users`, filled by a sign-up trigger); RPCs `is_username_available`, `get_public_profiles`, `delete_own_account`; private `avatars` bucket (2 MB, images only) |
| `20261212120000_member3_quests.sql` | `quest_progress` (per user + quest, guard trigger keeps completion and `xp_granted` permanent), `quest_photo_submissions` (`review_status` defaults to `pending_review`; clients can't change it), private `quest-photos` bucket (5 MB, images only, per-user folders) |
| `20261203120000_member5_gamification_social.sql` | `user_gamification`, `xp_transactions`, `achievements`, `user_achievements`, `badges`, `user_badges`, `monthly_challenges`, `user_monthly_challenges`, `notifications`; seeded catalog; `SECURITY DEFINER` RPCs |

**Gamification RPCs:** `award_xp`, `record_daily_checkin`, `increment_achievement_progress`, `advance_monthly_challenge`, `claim_monthly_challenge`, `pin_badge`, `get_leaderboard`, `create_notification`.

**Security rules the schema enforces:**
- Row-level security is enabled on every table, and users can read only their own rows. Catalog tables are readable by any signed-in user.
- Clients can **only `SELECT`** from the gamification tables. Every write goes through the `SECURITY DEFINER` RPCs, so a modified client cannot give itself XP.
- On `notifications`, clients may update `is_read` and delete rows, nothing more.
- On `profiles`, only `full_name`, `username`, `avatar_path` and `reduce_motion` can be updated.
- `anon` cannot execute any function.
- Other users' storage files are visible only when the file is that user's *current* avatar.
- The session tokens are kept in platform secure storage, not SharedPreferences.

`supabase/tests/*.sql` checks these rules. Run the scripts inside a transaction against a dev database after applying both migrations.

---

## 8. Testing

```bash
flutter test                         # unit, widget and performance tests (~190 cases)
flutter test integration_test        # end-to-end journeys (needs a device or emulator)
flutter analyze                      # flutter_lints
```

| Suite | Covers |
|---|---|
| `test/unit/` | Validators, models, image validation, locations, auth/profile and gamification controllers, XP and streak calculators |
| `test/widget/` | Auth screens, profile and settings, explore map, all gamification screens, the full gamification journey |
| `test/performance/` | Performance regression checks |
| `integration_test/` | Auth and profile journey, gamification journey |
| `test/helpers/` | Fake repositories and services, `test_app.dart`, gamification widget harness |

Call `AppRouter.reset()` between tests that register routes.

---

## 9. Known gaps and follow-ups

- **README.md is out of date.** It still says "no screens yet". Update it, or link it to this file.
- **MEMBER5_GAMIFICATION_GUIDE.md** still names `daily_challenge.dart` and daily challenges. The code now uses `monthly_challenge.dart`, `AppRoutes.monthlyChallenges` and `MonthlyChallengesScreen`.
- **Favorites are not saved.** They live in memory, with no table or repository yet.
- **TestingHomeScreen can be reached in production builds** from the Explorer Dashboard. Consider hiding it behind `kDebugMode`.
- **No Android or iOS folders**, so deep-link setup is still to do (see §3).
- **Member 4** still has no screens. Its event, profile slot and the quest completion listener are ready for it.
- **Quest photo review** has no moderator screen yet. Reviewers change `review_status` in the Supabase dashboard.
- **Account deletion leaves quest photos in storage.** Member 1's `deleteOwnFiles` only clears `avatars`. Database rows cascade, but files in `quest-photos/<uid>/` should be removed too.
- **No `.env` file** exists in the repo, which is correct because it is git-ignored. Each developer must create one (see §3) before the app can reach Supabase.
