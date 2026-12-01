# TaskFlow

TaskFlow is a Flutter task management app. This repository contains the initial Flutter platform scaffold and the application foundation.

## Run

```sh
flutter pub get
flutter run
```

## Project setup

The app uses Provider for state management. Firebase Authentication, Cloud Firestore, Firebase Messaging, local reminders, Google Sign-In, REST requests, persisted preferences, French/English/Arabic localization, Google Mobile Ads, and an offline SQLite task cache are integrated.

Firebase project `taskflow-eb787` is configured for Android (`com.taskflow.taskflow`), iOS (`com.taskflow.taskflow`), and web. `lib/firebase_options.dart` provides the generated client options, and `android/app/google-services.json` is the Android service configuration. `main.dart` initializes Firebase before starting the app. These client configuration values identify the Firebase apps; they are not server credentials. Keep service account keys and FCM server credentials out of the client project.

Enable Email/Password and Google providers in Firebase Authentication before using sign-in. The default Firestore database already exists in region `eur3`; review and configure its security rules before storing user data. Configure Google Sign-In's platform OAuth details (including Android SHA fingerprints) in Firebase/Google Cloud. Mobile Ads should use Google's official test unit IDs during development only.

## Implemented

- Email/password registration and sign-in, Google sign-in, password reset, and sign-out.
- A profile document at `users/{uid}` is created on first sign-in and refreshed on later sign-ins.
- Task create, list, edit, complete/reopen, and delete under `users/{uid}/tasks/{taskId}`.
- An offline-first SQLite cache stores each user's tasks on Android, iOS, and macOS. Local creates, edits, status changes, and deletions are queued and synchronized with Firestore after connectivity returns. Web and unsupported desktop targets use an in-memory fallback.
- User-owned task categories, category assignment, title search, and filtering by priority, category, and due date.
- Optional reminder date/time stored with each task and scheduled as a local Android/iOS notification; reminders follow the notification preference and are rescheduled when tasks change. Tapping a reminder opens its task after sign-in.
- Firebase Cloud Messaging registration, foreground notification display, background notification delivery, and navigation to a task when its notification is opened.
- A Cloud Function sends a push notification to a user's registered devices when that user creates a task. Device tokens are stored at `users/{uid}/devices/{token}`.
- User-scoped Firestore access is expected by the app; the deployed Firestore rules must allow the signed-in owner to read and write their profile, tasks, categories, and device tokens.
- Light/dark theme and language preference saved locally, with Arabic right-to-left layout.
- Drawer, bottom navigation, task tabs, named routes with arguments, and a nested planner navigator for date-specific tasks.
- Dashboard, task list/details, categories, settings, profile, insights, planner, planner day, productivity tips, sign-in, sign-up, and password reset screens.
- Productivity quote list loaded from DummyJSON using `http`, `FutureBuilder`, and `ListView.builder`.
- Google test banner on the dashboard and a Google test interstitial after every third new task.

## Push notifications deployment

The Flutter client registers the FCM token after sign-in. The Firestore rules include owner-only access to the `devices` subcollection. Install and deploy the backend after signing into the Firebase CLI:

```sh
cd functions
npm install
cd ..
firebase deploy --only firestore:rules,functions
```

The Cloud Function runs in `europe-west1` and sends a task-created notification through Firebase Admin SDK. Cloud Functions deployment requires the Firebase project to have billing enabled. Never add an Admin SDK service-account key or FCM server credential to the Flutter app.

The iOS Runner target has Push Notifications and Remote notifications background mode enabled. For iOS delivery, upload an APNs authentication key in Firebase Console → Project settings → Cloud Messaging and use a signing profile that supports push notifications. Android requests notification permission at runtime. Push delivery works on Android devices/emulators with Google Play services and iOS devices configured with APNs; web push is not included.

## REST and ads

The Productivity Ideas screen uses the documented DummyJSON quotes endpoint (`https://dummyjson.com/quotes`). This endpoint provides sample quote content, so it is an integration example and not user-generated or TaskFlow data.

The Android and iOS AdMob application IDs and banner/interstitial units in this repository are Google's sample test IDs. Replace them with your own AdMob app and unit IDs only when preparing a release. The app never uses live ad IDs in this implementation.

Feature code is organized under `lib/presentation`, `lib/models`, `lib/providers`, `lib/services`, and `lib/repositories`.

## Tests

Run Flutter unit and widget tests with:

```sh
flutter test
```

SQLite cache tests run against an isolated in-memory SQLite database and verify user isolation, task ordering, queued offline changes, deletion tombstones, and remote reconciliation.

Task repository tests use an in-memory Firestore fake. Firestore security rules are tested against the local Emulator Suite, using the isolated `demo-taskflow` project ID. The rules test requires Node.js 24.12 or newer and the Firebase CLI. Install the CLI if it is not already available, then install the Node test dependencies:

```sh
npm install --global firebase-tools
npm install
npm run test:firestore-rules
```

The rules test command starts only the Firestore emulator, loads `firestore.rules`, runs the Node test suite, and shuts the emulator down. These tests do not connect to the production Firebase project.

Local reminders are scheduled on the device and can be delayed by operating system battery policies; they are separate from FCM push notifications. See [FEATURES_ADDED.md](FEATURES_ADDED.md) for implementation details and [DEMO_GUIDE.md](DEMO_GUIDE.md) for the complete setup and walkthrough. Never place FCM server credentials in the client app.

## Platform note

On Windows, Flutter plugins may require Developer Mode or an elevated terminal to create symlinks while resolving/building plugins.
