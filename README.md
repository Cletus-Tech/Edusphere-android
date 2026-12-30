# Linkora

**A Cletus Tech communication product.**

Linkora is being developed as an independent Flutter application for Android and web. Its product direction includes private messaging, groups, updates/status, voice notes, media sharing, and voice/video calling.

## Current milestone

This repository starts the clean Linkora foundation. The current app is a UI and navigation foundation only. It does not yet connect to a production backend, send messages, authenticate users, upload media, or place calls.

## Technology

- Flutter and Dart
- Material 3
- GitHub Actions for automated analysis, tests, and build checks
- Backend and realtime provider to be selected and verified before integration

## Local development

Install the Flutter stable SDK, then run:

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

To create missing platform scaffolding locally if needed:

```bash
flutter create --platforms=android,web --project-name linkora --org com.cletustech .
```

## Product principles

- Separate from Lenora and other Cletus Tech products.
- Privacy and security designed in from the beginning.
- Clear separation between presentation, application logic, and backend services.
- Efficient data usage and graceful handling of poor connectivity.
- No hard-coded production credentials or secrets.

## Planned delivery

1. Application foundation and navigation
2. Identity, registration, and secure sessions
3. One-to-one messaging and realtime delivery
4. Attachments, voice notes, and message controls
5. Groups and updates
6. Voice/video calling
7. Security review, performance testing, and launch readiness

See `docs/PRODUCT_FOUNDATION.md` for the initial product scope and architecture decisions.
