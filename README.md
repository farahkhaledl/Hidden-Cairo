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

## Modules

| Member | Module | Docs |
|---|---|---|
| 1 | Authentication & User Profile | [docs/member1-auth-profile.md](docs/member1-auth-profile.md) – setup, how to get the current user, protected routes, profile extension slots |

Shared design system (from the Hidden Cairo visual reference): `lib/core/theme/` and
`lib/core/widgets/`.
