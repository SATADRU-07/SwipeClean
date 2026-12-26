# SwipeClean

**Swipe. Keep. Delete. Reclaim Space.**

A local-first Android photo and video cleaner built with **Flutter**, **Dart**, **Material 3**, **Riverpod**, **GoRouter**, **PhotoManager**, **Video Player**, **SQLite (`sqflite`)**, and **native Android MediaStore integration**.

## Key Features
- **First-launch experience**: Animated splash screen, 4-slide onboarding, and real Android 13+/14+ granular & selected-media permissions.
- **Home Dashboard**: Real device-wide storage (`StatFs`), accessible photo/video/screenshot counts, Smart Suggestions, 9+ cleaning categories, and SQLite Recent Activity.
- **Swipe Cleaner**: 4-direction gesture engine (Left: Queue delete, Right: Keep, Up: Favourite, Down: Skip) + Undo, photo pinch-to-zoom, explicit video playback controls, and session completion summary.
- **Cleaning Modes, Filters & Albums**: Quick Clean, Photos, Videos, Screenshots, Large Files, Old Media, Downloads, and Albums with persistent album exclusions.
- **Exact Duplicate Detection**: Two-stage on-device **SHA-256** content hashing (size grouping + streaming hash) cached in SQLite.
- **Safe Deletion Queue**: Android system consent dialogs via `MediaStore.createDeleteRequest` and `MediaStore.createTrashRequest` (API 30+). Never deletes silently.
- **Analytics & History**: Real `fl_chart` media distribution donut chart, queued vs confirmed-deleted tracking, and filterable operation history.
- **Settings & Adaptive Theme**: Midnight Blue + Electric Cyan identity supporting System / Dark / Light themes, haptics, swipe sensitivity, privacy info, and cache/review clearing.

## Privacy & Permissions
- Zero login, zero accounts, zero backend, zero cloud uploads.
- Requests only `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_VISUAL_USER_SELECTED` (Android 14+), and `READ_EXTERNAL_STORAGE` (`maxSdkVersion="32"`).
- Does **not** request `MANAGE_EXTERNAL_STORAGE`.

## Build & Release APK
```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
Release APK output: `build/app/outputs/flutter-apk/app-release.apk`

## Release Signing (Local Keystore)
1. Generate a keystore locally (never commit it):
   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias swipeclean
   ```
2. Copy `android/key.properties.example` to `android/key.properties` and fill in your credentials.
3. Rebuild with `flutter build apk --release`.
