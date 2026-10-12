# Catalyst

Catalyst is a mobile application for discovering activities, connecting with people, and organizing event participation. This branch adapts the existing PlanninGo codebase with a refreshed product identity and interface theme.

## Current scope

- Discover upcoming activities and browse by category.
- Search activities by title and view event details.
- Create and manage activities.
- Participate in events and interact with other users.
- Manage a profile and personal interests.
- Generate a personalized activity program when the backend service is configured.

## Technology

- Flutter / Dart mobile client
- Node.js and Express backend
- MongoDB
- REST APIs
- Socket.IO for real-time features

## Run locally

1. Configure the backend environment variables and database.
2. Start the backend from the `backend` directory using the scripts in `package.json`.
3. Review `frontend/lib/config.dart` and set the API URL appropriate for your device or emulator.
4. From `frontend`, run `flutter pub get` and then `flutter run`.

## Branch information

The `catalyst-v1` branch preserves the original `dev` branch and contains the Catalyst branding and interface updates. It is intended for review and testing before any merge.

**Project provenance:** Catalyst is an adapted version of the earlier PlanninGo project. The original implementation and the changes made in this branch should be distinguished in project documentation.
