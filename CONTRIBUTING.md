# Contributing to SwipeClean

Thank you for helping improve **SwipeClean**!

## Development Setup

1. Install the latest stable **Flutter SDK** and **Android SDK** (API 26–35).
2. Clone the repository and fetch dependencies:
   ```powershell
   git clone https://github.com/SATADRU-07/SwipeClean.git
   cd SwipeClean
   flutter pub get
   ```
3. Run static analysis and tests before opening a pull request:
   ```powershell
   flutter analyze
   flutter test
   ```
4. Build a debug APK for testing on a physical Android device:
   ```powershell
   flutter build apk --debug
   ```

## Guidelines

- Keep all media processing local and privacy-first.
- Never bypass Android's `MediaStore` user-consent deletion dialogs.
- Follow the existing feature-first folder structure and Riverpod patterns.
- Never commit keystore files (`*.jks`, `*.keystore`) or `android/key.properties`.
- Write meaningful commit messages that clearly describe each change.
