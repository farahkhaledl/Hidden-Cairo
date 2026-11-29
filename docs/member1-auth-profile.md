# Member 1 – Authentication & User Profile

Login · Register · Forgot Password · Reset Password · User Profile · Edit Profile · Settings
Flutter + Dart + Supabase (Auth, Postgres, Storage). Follows the repo's MVC layout:
`View → Controller → Repository/Service → SupabaseService → Supabase`.

---

## 1. Setup (one time)

### 1.1 Platform folders
The repo has no `android/` / `ios/` folders yet. From the repo root:

```bash
flutter create --platforms=android,ios --org io.hiddencairo --project-name hidden_cairo .
flutter pub get
```
(`flutter create .` keeps existing `lib/`, `pubspec.yaml` and tests.)

### 1.2 Environment
```bash
cp .env.example .env    # fill SUPABASE_URL + SUPABASE_PUBLISHABLE_KEY
flutter run --dart-define-from-file=.env
```
Only the **publishable/anon** key goes in the app. `SupabaseConfig.validate()` now refuses to
start if a `service_role` / `sb_secret_…` key is supplied by mistake.

### 1.3 Database + storage
```bash
supabase link --project-ref <ref>     # or use the local stack: supabase start
supabase db push                      # applies supabase/migrations/*member1_auth_profiles.sql
supabase test db                      # runs supabase/tests/member1_security_test.sql (local only)
```

### 1.4 Supabase dashboard
| Setting | Value |
|---|---|
| Authentication → URL Configuration → **Redirect URLs** | `io.hiddencairo.app://auth-callback` |
| Authentication → Providers → Email → **Confirm email** | On for production (app handles both) |
| Authentication → Providers → Email → **Secure email change** | On |
| Authentication → Policies → **Minimum password length** | 8 (matches the app) |
| Authentication → Attack protection → **Leaked password protection** | On (Pro plan) |

### 1.5 Deep links (email confirmation + password reset)
**Android** – `android/app/src/main/AndroidManifest.xml`, inside the main `<activity>`:
```xml
<intent-filter>
  <action android:name="android.intent.action.VIEW" />
  <category android:name="android.intent.category.DEFAULT" />
  <category android:name="android.intent.category.BROWSABLE" />
  <data android:scheme="io.hiddencairo.app" android:host="auth-callback" />
</intent-filter>
```
**iOS** – `ios/Runner/Info.plist`:
```xml
<key>CFBundleURLTypes</key>
<array><dict>
  <key>CFBundleURLSchemes</key><array><string>io.hiddencairo.app</string></array>
</dict></array>
<key>NSCameraUsageDescription</key>
<string>Take a profile photo for your Hidden Cairo explorer profile.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Choose a profile photo for your Hidden Cairo explorer profile.</string>
```
**Android secure storage** – `flutter_secure_storage` needs `minSdkVersion 23`
(`android/app/build.gradle(.kts)` → `minSdk = 23`). Also set
`android:allowBackup="false"` on `<application>` so the encrypted session isn't restored onto
another device by Auto Backup.

---

## 2. How other members use this module

```dart
import '../controllers/auth_scope.dart';

final uid     = context.currentUserId;     // String? – null when signed out
final profile = context.currentProfile;    // UserProfile? – displayName, username, avatarUrl, initials
final auth    = context.auth;              // AuthController – requireUserId(), isSignedIn, signOut()
```
Widgets that read these rebuild automatically on login, logout and profile changes.

**Routes** – register your screens once (e.g. in `app.dart` next to `registerAuthRoutes()`).
Routes are **protected by default**; signed-out users get Login and land on your route after
logging in:
```dart
AppRouter.register(AppRoutes.map, (context, args) => const MapScreen());
```

**Home** – replace `SignedInPlaceholder` in `app.dart` with Member 2's Home / bottom-nav shell.
`ProfileScreen(embedded: true)` can be used directly as the Profile tab.

**Showing your data on the Profile screen** – no edits to Member 1's files needed:
```dart
ProfileExtensions.register(ProfileSlot.header,   id: 'm5.level',       builder: (c, p) => LevelBar(userId: p.id));
ProfileExtensions.register(ProfileSlot.stats,    id: 'm5.badges',      builder: (c, p) => StatTile(...));
ProfileExtensions.register(ProfileSlot.sections, id: 'm4.collections', builder: (c, p) => CollectionsPreview(...));
```
Nothing is rendered until a module registers, so the profile never shows fake XP or badges.

**Other users' names/avatars (leaderboard, social)** – `profiles` is private (own row only).
Use the RPC, which returns only `id, display_name, avatar_path`:
```dart
final rows = await SupabaseService.instance.client
    .rpc('get_public_profiles', params: {'p_ids': userIds});
```
Then call `createSignedUrl` on `avatars` for each `avatar_path` (current avatars are readable
by signed-in users).

**Your tables** – reference users as
`user_id uuid not null references auth.users(id) on delete cascade` with RLS
`using ((select auth.uid()) = user_id)`, so account deletion removes your data too.

**Shared design system** – `lib/core/theme/` (`HcColors`, `HcText`, `HcTheme`, `HcMotion`)
and `lib/core/widgets/` (`HcButton`, `HcTextField`, `HcCard`, `CairoBackdrop`,
`PyramidEmblem3D`, `WingedAvatar`, `showHcConfirm`, `HcFeedback`) are generic. Please reuse
them so every screen matches the reference.

---

## 3. Architecture

| Layer | Files |
|---|---|
| Config | `config/supabase_config.dart` (+secret-key guard), `config/auth_config.dart` |
| Services | `services/auth_service.dart`, `avatar_storage_service.dart`, `image_picker_service.dart`, `secure_session_storage.dart`, `supabase_service.dart` (PKCE + secure storage) |
| Repository | `repositories/profile_repository.dart` |
| Models | `models/user_profile.dart` (`AuthUser`, `UserProfile`, `ProfileUpdate`), `models/auth_event.dart` |
| Controllers | `controllers/auth_controller.dart`, `profile_controller.dart`, `auth_scope.dart` |
| Errors | `core/errors/app_exception.dart` (`AuthFailure` added to the sealed hierarchy), `core/errors/supabase_error_mapper.dart` |
| Utils | `core/utils/validators.dart`, `password_strength.dart`, `image_validator.dart`, `date_format.dart` |
| Routing | `core/routing/app_routes.dart`, `app_router.dart` (guard), `views/auth/auth_gate.dart` |
| Views | `views/auth/*`, `views/profile/*`, `views/settings/*` |

State management uses Flutter's own `ChangeNotifier` + `InheritedNotifier` (no extra package).
Services and repositories are interfaces, so tests use in-memory fakes.

---

## 4. Security design

* **Supabase Auth only.** Passwords are never stored or logged by the app. Login validation only
  checks presence, so it never reveals the password rules.
* **PKCE flow.** Deep links carry a one-time code, not tokens.
* **Session in Keychain/Keystore** via `SecureSessionStorage` (supabase_flutter defaults to
  plain SharedPreferences).
* **Expired or revoked sessions.** A `signedOut` event from anywhere sends the user to Login and
  clears the navigation stack, so no protected screen stays reachable.
* **Duplicate requests.** Buttons disable while loading, and `AuthController` de-duplicates
  in-flight operations.
* **No sensitive logs.** `debug: false` on Supabase, and the error mapper logs only error codes
  (debug builds). Users only see friendly messages, never raw backend errors.
* **RLS on `profiles`.** Users can select or update their own row only, with no insert or
  delete from clients. Column privileges block changing `id` or `created_at`.
* **Server-side validation.** CHECK constraints mirror the client rules (name, username,
  avatar path). The sign-up trigger sanitises metadata so bad input can't break sign-up.
* **No IDOR via avatars.** `avatar_path` must sit inside the owner's own folder (CHECK). Storage
  policies only allow uploading or deleting under `<auth.uid()>/`, with strict file names. There
  is no UPDATE policy, so files can never be overwritten.
* **Upload validation.** Magic-byte sniffing (not file name), 2 MB cap, and on-device downscale
  to 1024 px. The bucket enforces the size and MIME limits server-side.
* **Private bucket and signed URLs** (1 h). Other users can read only *current* avatars, not old
  or orphaned files.
* **Email changes** go through Supabase verification. Email is never copied into `profiles`.
* **Account deletion** requires typing DELETE and re-verifying the password. The RPC only ever
  deletes `auth.uid()`, and `ON DELETE CASCADE` handles the rest.
* **Email enumeration resistance.** Forgot Password shows the same confirmation whether or not
  the account exists.

### Limitations that the client can't fix
1. **Content-type spoofing at the bucket.** Storage checks the declared MIME type, not the bytes.
   A modified client could upload non-image bytes as `image/png` into *its own* folder. The
   private bucket and signed URLs limit the impact. A fully byte-verified pipeline needs an Edge
   Function.
2. **`delete_own_account` privileges.** It relies on the `postgres` role being allowed to delete
   from `auth.users` (standard on hosted Supabase). If a project returns *permission denied*,
   replace the RPC with an Edge Function using the service-role key (server-side only).
3. **Brute-force protection.** This is Supabase Auth's built-in rate limiting. Tune it under
   Auth → Rate Limits and consider enabling CAPTCHA.
4. **iOS Keychain persistence.** Keychain items survive app uninstall, so a reinstall can restore
   the last session. Clear it on first launch if the team prefers.
5. **Account deletion and storage.** Storage files are removed by the client before deletion. If
   that step fails, the orphaned files are unreadable to others (policy) but still take up space.

---

## 5. Design implementation (matches the reference board)

* Palette sampled from the reference: plum/charcoal `#1F1622`, antique gold `#D3A363`, bronze
  `#AF7A40`, ivory `#F3E7D3`.
* Type: **Cormorant Garamond** for titles ("Hidden Cairo", "My Profile"), **Cinzel** engraved
  capitals for section labels, **Manrope** for forms and body. Fonts are bundled (OFL), with no
  runtime download.
* **Real 3D emblem** (`PyramidEmblem3D`). It is an actual mesh (stepped pyramid, gilded capstone,
  orbit ring) rotated with yaw/pitch matrices, perspective-projected, back-face culled,
  depth-sorted and Lambert-lit each frame in a `CustomPainter`. It plays one 1.6 s intro turn,
  then rests. Drag to spin, with an inertial fling. Static under reduced motion. No engine or
  assets, so it's light on mid-range phones.
* **Layered Cairo skyline** (`CairoBackdrop`). It is vector-drawn: stars, crescent, pyramids,
  Mamluk domes and minarets, lit windows and palms. The three depth layers move by different
  amounts when the keyboard opens (parallax), with no continuous animation.
* **Winged avatar** in a gold sweep-gradient frame, as in the reference profile. A photo change
  cross-fades with a small scale settle, and there's a Hero transition from Profile to Edit.
* **Motion.** Staggered entrances, button press scale and haptic, a shake on a failed submit, an
  animated eye toggle, an animated strength meter and a save button that morphs into a check.
  Everything collapses to instant when the OS or in-app **Reduce motion** setting is on (synced
  to the profile).
* **Accessibility.** 48 dp+ targets, semantic headers and labels, live regions for errors, icons
  alongside colour for every state, text scaling, `AutofillGroup` with correct autofill hints,
  and keyboard actions that move between fields.
