# PathBondhu

> **"Keep learning, even when your connection drops."**  
> Offline-first Flutter LMS student companion built for the Borno Code Flutter Developer assessment.

## Highlights

- **Offline-first architecture (`sqflite` + outbox queue):** Courses, lessons, progress, bookmarks, notes, and watch history persist locally in SQLite. Mutations queue in `outbox_mutations` with device-generated UUIDs and flush via `POST /sync/push` + atomic cursor `GET /sync/pull` inside one SQLite transaction.
- **Resilient error & sync handling:** Typed `Result<T>` / `Failure` mapping (never raw exceptions), single-flight token refresh, permanent server-rejection drop (`NOT_ENROLLED`, `FORBIDDEN`, `NOT_FOUND`, etc.), exponential backoff + jitter for transient failures, `INVALID_CURSOR` recovery, and graceful WebSocket fallback (`sync.changed` + live chat).
- **Calm, clutter-free sync UX:** Background sync runs silently on student screens with a subtle offline banner only when disconnected. Full queue, cursor, WebSocket, and `GET /health` latency metrics live inside **Profile → Sync diagnostics**.
- **Complete student learning experience:**
  - Instant-open **Home** with **`Resume at mm:ss`** hero card, **Featured courses** rail, and **Popular courses** (never a bare empty screen).
  - **My Courses** (purchased-first filters), **Explore** (debounced search, category chips, deterministic sorting with `id` tie-breaking).
  - **Lesson Viewer** with `video_player` streaming, mid-video resume (`max(local, server)`), 5 s playing / 1 s paused / lifecycle autosave, **Fullscreen Video** (rotation-friendly, never locks orientation), **Audio Lesson** waveform card, **Timestamped Video Bookmarks** (with scrubber tick markers, inline jump pills, and dedicated **Bookmarks → Videos** tab), and **Study Notes** (kept cleanly separate from quick video bookmarks).
  - **Watch History** grouped by Today / Yesterday / Earlier with mini-thumbnail progress bars and exact-second resume.
  - **Secondary features:** Course Chat (WS live refresh), Course Reviews, Notifications, Account & Active Sessions, Forgot/Reset Password.
- **Design & Accessibility:** **Oxford Cobalt + Alabaster/Graphite + Burnished Gold** two-tier `ThemeExtension` tokens (Light & Dark), bundled OFL fonts (`Space Grotesk` + `Inter`), WCAG 2.2 AA `4.5:1` contrast verified in tests, **English ↔ বাংলা** live language switcher persisted before first paint, `>= 48 dp` touch targets, reduced-motion support, `flutter-unslop` score **`4 / 100` (`designed`)**.

## Architecture

```text
lib/
├── main.dart / bootstrap.dart   # Restores theme, haptics, EN/BN locale, font licenses, SQLite before paint
├── app/                         # app.dart, go_router (17 routes), l10n/, theme/
├── core/                        # constants, clockProvider, Result/Failure, ErrorMapper, Dio, WS, SQLite, outbox
├── data/                        # DTOs, isolated SyncEnums, LocalCacheStore, LearningLocalReader, repo impls
├── domain/                      # Pure Dart entities & repo contracts (zero Flutter/network imports)
└── presentation/                # splash, auth, home, courses, lessons, profile, secondary, shared, state (Riverpod 3.x)
```

## Honest Notes on Offline Media

Courses, lessons, progress, bookmarks, notes, and watch history are persisted in SQLite. For video lessons, ExoPlayer/Media3 keeps already-buffered segments in memory during active playback (so short clips keep playing if connectivity drops mid-stream), but videos are **not** persistently downloaded to disk for cold offline playback.

## Run & Verify

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

*(Zero secrets or passwords are committed. Sign in with your assessment test student account or register a new student account inside the app.)*

## Build Release APK

```bash
flutter build apk --release
```
