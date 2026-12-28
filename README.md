# PathBondhu

**Keep learning, even when your connection drops.**

An offline-resilient Flutter education app built for Borno Code's Mobile App Developer (Flutter) job task. Instead of adding unnecessary features, PathBondhu focuses on the core daily challenges students face on unstable networks: **instant cached startup, safe progress persistence, clear purchased-course navigation, and understandable error recovery.**

---

## Why PathBondhu?

| Real-World Problem | PathBondhu Solution |
|---|---|
| Unstable internet connections | Local cache as source of truth, global offline banner, idempotent retries with exponential backoff |
| Unexpected interruptions | Local autosave & 1-tap **Continue Learning** resume |
| Hard to find purchased content | Purchased-first 4-tab navigation (`Home`, `My Courses`, `Explore`, `Profile`) |
| Lost progress & opaque errors | Persisted outbox sync queue (`Synced` / `Waiting to sync` / `Retry`), typed `Failure` mapping, Profile **Sync Diagnostics** sheet |

---

## Architecture

```text
lib/
├── main.dart / bootstrap.dart
├── app/          # app.dart, routing, theme/ (Daylight Study tokens + ThemeExtension)
├── core/         # constants, clock seam, Result/Failure, network (Dio + WS + connectivity), storage (cache + outbox), utils
├── data/         # DTOs, remote/local datasources, repository implementations
├── domain/       # Pure Dart entities, rules, repository interfaces (zero Flutter/network imports)
└── presentation/ # auth, home, courses, lessons, exams, profile, shared, state (Riverpod 3.x)
```

---

## Backend Configuration

- **REST Base URL:** `https://jobs-task-api.bornocode.com/api/v1`
- **WebSocket:** `wss://jobs-task-api.bornocode.com/ws`
- **API Docs:** `https://jobs-task-api.bornocode.com/docs`

*(Override endpoints at build/run time with `--dart-define=API_BASE_URL=...` and `--dart-define=WS_URL=...`.)*

---

## Getting Started

```bash
# 1. Install dependencies
flutter pub get

# 2. Static analysis & tests
flutter analyze
flutter test

# 3. Run the app
flutter run

# 4. Build release APK
flutter build apk --release
```

### Demo / Test Login
*Add reviewer test credentials only in the submission Notes field (do not commit personal secrets).*

---

## Bundled Assets
- **Fonts:** `Space Grotesk` (500–700) & `Inter` (400–700), bundled locally under `assets/fonts/` with OFL licenses so the app renders immediately offline.
