# Linkora

**A Cletus Tech communication product.**

Linkora is an independent Flutter application for Android and web, built for private communication and everyday connection.

## Current foundation

The current Flutter foundation includes:

- A dedicated welcome, registration and sign-in experience.
- Email and confirm-email fields, password and confirm-password validation.
- Optional phone number collection in the Linkora profile.
- Password recovery and password update screens.
- Supabase Auth integration and session-aware app routing.
- A separate Linkora Supabase project and profile data.

Phone number collection is currently for profile contact information. Phone-number sign-in and SMS verification require phone auth and an SMS provider to be configured separately in Supabase.

## Product direction

The planned communication experience includes:

- Private one-to-one messaging
- Groups and community conversations
- Updates and status
- Voice notes and media sharing
- Voice and video calling

These messaging capabilities are product roadmap items and should not be considered complete until implemented and tested end to end.

## Technology

- Flutter and Dart
- Material 3
- Supabase Auth and database
- GitHub Actions for automated analysis, tests, Android APK builds and Flutter web preview deployment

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

1. Complete identity and secure session flows
2. One-to-one messaging and realtime delivery
3. Attachments, voice notes and message controls
4. Groups and updates
5. Voice/video calling
6. Security, performance and launch-readiness review
