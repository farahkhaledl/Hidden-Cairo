# Hidden-Cairo
Hidden Cairo  🏛️  An interactive Flutter mobile application that transforms exploring Cairo into an exciting cultural adventure. Discover hidden historical landmarks, solve location-based quests, complete photo challenges, unlock historical stories, and earn rewards through gamification.

## Tech stack

- **Frontend:** Flutter + Dart (null safety)
- **Backend:** Supabase
- **Database:** PostgreSQL (migrations in `supabase/migrations`)

## Architecture (MVC-inspired)

```
lib/
├── main.dart            # Entry point: error handlers + Supabase init + runApp
├── app.dart             # Root MaterialApp
├── config/              # Centralized configuration (Supabase URL/key)
├── models/              # Data structures / database entities
├── views/               # UI layer (screens) — no screens yet
├── controllers/         # App logic; connects views ↔ repositories/services
├── services/            # External services (Supabase client)
├── repositories/        # Database access, one per entity/table
├── core/
│   ├── constants/       # App-wide constants
│   ├── theme/           # Colors, typography, ThemeData
│   ├── routing/         # Route definitions
│   ├── utils/           # Core helpers
│   ├── errors/          # AppException types + ErrorHandler
│   └── widgets/         # Shared reusable widgets
└── utils/               # General-purpose helpers
```

Data flow: `View → Controller → Repository → SupabaseService → Supabase`,
with results returned as `Model`s and errors as `AppException`s.

## Setup

1. Copy the env template and fill in your Supabase project values:
   ```bash
   cp .env.example .env
   ```
   Use the **publishable (anon) key** only. Never use the service-role key in the app.
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Run:
   ```bash
   flutter run --dart-define-from-file=.env
   ```

## Approaches used (where to find them)

| Topic | Approach | Where |
|---|---|---|
| Platform | Cross-platform: one Flutter (Dart) codebase for Android, iOS and web | whole project |
| State | Local state with `StatefulWidget` + `setState()` | most screens, e.g. `views/planner/planned_visits_screen.dart` |
| State | Constructor passing (props + callbacks) | `views/explore/location_details_screen.dart` (`_FavoriteButton(isFavorite, onTap)`) |
| State | `InheritedWidget` + `ChangeNotifier` | `controllers/*_scope.dart`, `controllers/*_controller.dart` |
| State | `ValueNotifier` + `ValueListenableBuilder` | `views/explore/widgets/ai_guide_sheet.dart` |
| State | Riverpod `Notifier` / `NotifierProvider` | `providers/collection_view_providers.dart` |
| Backend | Backend-as-a-Service: Supabase (auth, Postgres, storage) | `services/`, `repositories/` |
| Local data | SQLite with `sqflite` + `path`: `toMap`/`fromMap`, CRUD with `where`/`whereArgs`, `ConflictAlgorithm.replace`, transaction, batch, `onUpgrade` | `services/local_database.dart`, `models/planned_visit.dart` |
| Media | `Image.asset` (bundled) | `views/explore/location_details_screen.dart` |
| Media | `FadeInImage` + `transparent_image` (network) | `views/collection/widgets/photo_memory_image.dart` |
| Media | `image_picker` + `Image.memory` | `views/quests/photo_challenge_screen.dart` |
| AI | Cloud AI by direct REST call (`http`), JSON parsing, loading + error states | `services/ai_guide_service.dart`, `views/explore/widgets/ai_guide_sheet.dart` |
| UI | Material 3 theme, bundled fonts | `core/theme/hc_theme.dart` |
| UI | `showDatePicker`, `SnackBar`, `showDialog`, `DropdownButton`, `Dismissible`, `RefreshIndicator`, `ListView.builder` | `views/explore/location_details_screen.dart`, `views/planner/planned_visits_screen.dart` |
| UI | `MediaQuery` (`viewInsetsOf`), `LayoutBuilder` | `views/explore/widgets/ai_guide_sheet.dart`, `views/explore/explore_map_screen.dart` |
| Navigation | `Navigator.push` + `MaterialPageRoute`, and named routes | `views/settings/settings_screen.dart`, `core/routing/` |
| Debugging | `debugPrint()` + Flutter DevTools | `services/local_database.dart`, `services/ai_guide_service.dart` |
| Secrets | `--dart-define-from-file=.env` read with `String.fromEnvironment` | `config/supabase_config.dart`, `services/ai_guide_service.dart` |

`OPENAI_API_KEY` in `.env` is optional; without it the AI guide button explains how to turn it on.
For a real release, call the AI API from a backend (e.g. a Supabase Edge Function) so the key is not inside the app.
