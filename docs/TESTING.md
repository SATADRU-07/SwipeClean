# Testing Guide

This document describes how to run static analysis and tests locally for **SwipeClean**.

## Prerequisites

- Flutter SDK installed and available on your `PATH`.
- Dependencies fetched:
  ```bash
  flutter pub get
  ```

## Static Analysis

Run the Dart analyzer using the rules defined in `analysis_options.yaml`:

```bash
flutter analyze
```

## Running Tests

Execute the unit and widget test suite under `test/`:

```bash
flutter test
```

## Continuous Integration

The repository includes a GitHub Actions workflow under `.github/` that runs analysis and tests automatically on updates.