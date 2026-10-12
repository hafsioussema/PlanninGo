# Catalyst — Flutter client

Catalyst is a Flutter application for discovering activities, connecting with people, managing events, and organizing participation. This client is maintained on the `catalyst-v1` branch.

## Requirements

- Flutter SDK compatible with Dart `^3.8.1`
- The Catalyst backend running locally
- A configured MongoDB connection for the backend

## Run Catalyst in Chrome

From this directory:

```bash
flutter pub get
flutter analyze
flutter run -d chrome
```

To create a production web build:

```bash
flutter build web --release
```

The generated site is written to `build/web`.

## Backend configuration

Review `lib/config.dart` before running the app. For Flutter Web on the same computer as the backend, the API URL normally uses `http://localhost:5050`. Start the backend before testing sign-in, activities, messaging, or image uploads.

## Testing checklist

1. Open the app in Chrome and check sign-in/sign-up.
2. Browse activities and open an activity details page.
3. Test event creation, including thumbnail/gallery upload.
4. Test profile editing and profile photo upload.
5. Check messaging, requests, friends, and sign-out.
6. Test the layout at desktop and narrow browser widths.

## Project history

Catalyst is an adapted version of the earlier PlanninGo application. The `catalyst-v1` branch contains the Catalyst branding and interface updates; it does not replace the original branches.
