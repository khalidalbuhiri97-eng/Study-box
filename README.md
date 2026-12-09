# Box

**Box** is a Flutter workspace app with messaging and productivity features.

## Project

- Flutter / Dart mobile application.
- Supabase authentication and backend services.
- The app entrypoint starts the Box/Supabase runtime only; legacy Zulip account and notification startup is not invoked.
- Shorebird code-push configuration.
- Android application label: Box.

## Development

Use the Flutter SDK version compatible with the project's current dependencies. From the repository root:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Branding

The application identity is **Box**. The approved Box app artwork is `assets/images/box_logo.jpg`; the Android launcher source is `assets/app-icons/box-app-icon.jpg`. Do not reintroduce legacy Zulip logos, login screens, or branded app assets.

## Licensing

This repository retains its existing open-source license and required third-party notices. Messaging protocol and transport components remain in place where required for application functionality.
