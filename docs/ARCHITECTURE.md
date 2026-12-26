# SwipeClean Architecture

SwipeClean uses a **feature-first MVVM** architecture powered by **Riverpod** for state management and **GoRouter** for navigation.

## Directory Layout

- `lib/app/` — Root `SwipeCleanApp`, `AppConfig`, and `GoRouter` configuration.
- `lib/core/` — Theme tokens, reusable glassmorphic widgets, formatters, permissions, and platform services.
- `lib/data/` — Local SQLite database (`sqflite`) for review states, cached SHA-256 hashes, and cleaning history.
- `lib/domain/` — Shared media metadata entities and repository interfaces.
- `lib/features/` — Self-contained feature modules:
  - `splash/` — Animated entry screen and launch routing.
  - `onboarding/` — 4-slide introduction carousel.
  - `permissions/` — Android 13+/14+ granular and selected-media permission flow.
  - `home/` — Dashboard with real `StatFs` storage overview and accessible counts.
  - `cleaning/` — 10-category Clean Hub, filterable category grid, and filter/sort models.
  - `swipe/` — 4-direction gesture engine, media card preview, video controls, and undo stack.
  - `albums/` — Device album browser with sorting and Quick Clean exclusion toggles.
  - `duplicates/` — Two-stage on-device SHA-256 duplicate detection and run history.
  - `deletion_queue/` — One-tap batch review invoking Android `MediaStore` consent dialogs.
  - `analytics/` — Storage distribution (`fl_chart`), review activity, and progress views.
  - `history/` — Filterable log of confirmed deletion and trash operations.
  - `settings/` — Adaptive theme, haptics, swipe sensitivity, privacy info, and data controls.

## Safety & Privacy Model

- **Zero silent deletion**: Swiping left only queues media locally in SQLite (`media_reviews`).
- **System consent**: Actual deletion invokes `MediaStore.createDeleteRequest` / `createTrashRequest` on Android 11+ (with `PhotoManager.editor.deleteWithIds` fallback on API 26–29).
- **On-device processing**: Media scanning, duplicate hashing, and analytics stay local on the device.
