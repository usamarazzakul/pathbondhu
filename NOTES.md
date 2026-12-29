# PathBondhu — Technical Notes

## Summary
- **Package:** `com.usamarazzakul.pathbondhu` (`1.0.0+1`)
- **State & DI:** Riverpod 3.x (`Notifier`, `AsyncNotifier`, throwing DI seams overridden in `bootstrap.dart`)
- **Local DB:** `sqflite` + `path` (`sqflite_common_ffi` in tests)
- **Tested Physical Device:** Samsung Galaxy S22 (`SM S901U1`, Android 16 / API 36, `android-arm64`)
- **Design Audit:** `flutter-unslop` **`4 / 100` (`designed`)** · `unslop-anything` **`0` findings**
- **Release APK Size & SHA-256:** `56.28 MB` (`59,012,843 bytes`) · `C514E448F03FE9B5FC88D20317B17B3FCC6B16B5D3BE8D8720C77BEB4285F642` (built from `195a827`)

## Key Trade-Offs
- **`sqflite` + durable outbox queue:** Survives OS kills/restarts and keeps offline progress reliable without codegen overhead.
- **Permanent-error drop (`SyncRepositoryImpl`):** Rejections like `NOT_ENROLLED` or `FORBIDDEN` are cleared from the outbox instead of retrying forever; unenrolled preview lessons skip queueing progress locally.
- **Silent student sync UI:** Detailed sync metrics live inside **Profile → Sync diagnostics**, keeping normal screens calm.
- **Video bookmarks vs. Study notes:** Quick 1-tap video bookmarks reuse the backend `Note` schema (`isVideoBookmark`) for zero-guess offline sync while staying strictly separated in the UI (`Bookmarks → Videos` vs. `Study notes`).
- **Orientation-safe fullscreen video:** Shares the live `VideoPlayerController` with sticky immersive mode without calling `setPreferredOrientations`, so rotating the phone adapts naturally.
- **Lightweight EN/BN localization:** Zero-codegen `AppStrings` persisted via `AppPrefsStore` before first paint (covers core navigation, Auth, Home, My Courses, Explore, Bookmarks, Watch History, Notes Hub, Course Detail, Lesson Viewer actions, and Profile). Dynamic server content stays verbatim.

## Known Limitations
- Videos are buffered in ExoPlayer memory during active playback only (not persistently downloaded to disk for cold offline playback).
- Online-only modules (quizzes, assignments, certificates, payments) were deferred to prioritize reliability on the core study and sync loop.
- Verified on Android 16 physical hardware; iOS builds and `workmanager` OS scheduling were not run.
- Some deeper secondary sub-labels (Sync Diagnostics body, Account Settings, Course Chat/Reviews) remain English-only.

## AI Tool Usage (Honest Log)
AI coding assistance supported scaffolding, refactoring, test writing, and documentation. API schema exploration, database choice (`sqflite`), product UX decisions (Oxford Cobalt palette, silent student sync UX, video bookmarks separation, watch history, EN/BN switching), live Samsung Galaxy S22 QA, and final verification were owned by the developer. Zero credentials, tokens, or APKs are committed.
