# Harmony

A Shruti app (pitch drone) for everyone.

## About

Harmony is a simple pitch drone for finding and practicing with your **Sa**.

## Features (current release)

* 12 Sa pitches (C through B)
* Real tanpura recordings (pilot set)
* Play and pause

Find My Shruti / Assist Mode is implemented in the codebase but **disabled**
for the initial Play Store launch (`AppConfig.enableFindMyShruti = false`).

## Tech Stack

* Flutter
* Dart

## Getting Started

### Prerequisites

* Flutter SDK
* Dart SDK
* Android Studio (for Android builds)

### Run locally

```bash
flutter pub get
flutter run
```

### Release (Android / Play Store)

1. Follow [documentation/android-release-signing.md](documentation/android-release-signing.md) to create your upload keystore.
2. Confirm tanpura licensing in [documentation/ATTRIBUTION.md](documentation/ATTRIBUTION.md).
3. Build: `flutter build appbundle --release`
4. Upload the `.aab` in Play Console and complete Data Safety.

## Development

The project follows:

```text
DEV → QA → PROD
```

Versioning and release guidelines are documented in `.cursor/rules/versioning.mdc`.

## Status

Preparing first Play Store release (Shruti-only).
