# Features Added in the Final Project Pass

This document describes the features implemented from the remaining TaskFlow requirements and where their code lives. It covers the latest feature pass; it does not replace the project overview in `README.md`.

## Offline SQLite task database

`lib/repositories/task_local_store.dart` provides a user-scoped SQLite task cache on Android, iOS, and macOS. Task screens read from the local database immediately, while Firestore snapshots refresh synchronized rows in the background.

Creates, edits, status changes, and deletions are written locally first. Each offline operation carries a pending marker, so a later cloud snapshot cannot overwrite an unsynchronized local change. `TaskRepository.synchronize` replays the queue when Firestore becomes available and then clears the marker. Deleted tasks use local tombstones so they remain hidden until the cloud deletion succeeds.

The implementation uses an in-memory fallback on web and unsupported desktop targets, avoiding regressions on platforms without the `sqflite` plugin. `test/task_local_store_test.dart` exercises the actual SQLite schema with an in-memory native database.

## Firebase Cloud Messaging

### Client behavior

`lib/services/push_notification_service.dart` registers an FCM token after a user signs in on Android or iOS. The token is stored in that user's Firestore device collection:

```text
users/{uid}/devices/{fcmToken}
```

The service listens for foreground messages and displays them as local notifications. When a user taps a push notification, it reads `userId` and `taskId` from the message data and opens the corresponding task details route. Background message handling is registered in `lib/main.dart`; Android and iOS display notification payloads through their operating systems while the app is backgrounded.

The notification preference in Settings controls push registration and local task reminders. Disabling notifications removes the current token from Firestore and deletes it from Firebase Messaging. Signing out also attempts to remove the token. Token cleanup failures do not prevent a user from signing out.

`firestore.rules` permits a signed-in user to manage only the device documents below their own `users/{uid}` document.

### Action-triggered push

`functions/index.js` exports `notifyOnTaskCreated`. When Firestore creates a document at `users/{uid}/tasks/{taskId}`, the function sends a notification to the FCM tokens registered for that user. It removes tokens Firebase reports as no longer registered. Tokens are sent in batches so accounts with many devices do not exceed the multicast limit.

The client never sends FCM messages and contains no Admin SDK key. The function uses the Firebase Admin SDK and is configured for `europe-west1` with the Node.js 22 runtime (`firebase.json`, `functions/package.json`).

### Deployment and platform setup

Deploy the database rules and the function after installing the Firebase CLI and signing in to the correct project:

```sh
cd functions
npm install
cd ..
firebase use taskflow-eb787
firebase deploy --only firestore:rules,functions
```

Cloud Functions deployment requires a Firebase billing plan that supports Functions. For iOS, the Runner target has Push Notifications and the Remote notifications background mode enabled. Upload an APNs authentication key in Firebase Console → Project settings → Cloud Messaging, and sign with a profile that includes push notification entitlement. Android asks for notification permission at runtime.

## Google Mobile Ads test integration

`lib/services/ad_service.dart` initializes Google Mobile Ads on Android and iOS, loads a test interstitial, and exposes the banner widget. `lib/presentation/dashboard_screen.dart` displays a banner. `lib/presentation/tasks_screen.dart` requests an interstitial after each third newly created task; edits do not count.

The platform application IDs are set in `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist`. Banner and interstitial unit IDs are selected by platform in `AdService`. All IDs are Google's sample test IDs, not live account IDs. Keep them for demos and development; use your own AdMob IDs only when preparing an actual release.

## REST productivity ideas

`lib/presentation/advice_screen.dart` requests `https://dummyjson.com/quotes?limit=12` with the `http` package. It decodes the JSON `quotes` array and renders it with `FutureBuilder` and `ListView.builder`. Loading, empty, network/server error, and retry states are handled in the screen. The response is sample motivational content from DummyJSON; it is not stored in Firestore.

## New screens and navigation

The drawer now opens:

- **Profile** (`lib/presentation/profile_screen.dart`): displays the signed-in user's photo, name, email, account ID, and sign-out action.
- **Planner** (`lib/presentation/planner_screen.dart`): groups tasks that have due dates. Selecting a day opens that day's tasks through a nested `Navigator` route and passes the selected `DateTime` as an argument.
- **Insights** (`lib/presentation/insights_screen.dart`): shows completion rate, open-task count, and open high-priority tasks from the user's task stream.
- **Productivity Ideas** (`lib/presentation/advice_screen.dart`): shows the REST API content described above.

Together with sign-in, password reset, dashboard, task list, task details, categories, and settings, the app contains at least ten distinct screens. Sign-up is a mode in the authentication screen rather than a separate route.

## Form validation and localization additions

Category creation now uses a `Form` and `TextFormField` validator so a blank category cannot be saved. Its error message is translated in `lib/l10n/app_strings.dart` for French, English, and Arabic.

`lib/main.dart` initializes `intl` date symbols for all three supported locales. The app's existing locale preference, Material localization delegates, and Arabic text direction provide the language switching and RTL behavior.

## Configuration and documentation map

| Path | Purpose |
| --- | --- |
| `lib/services/push_notification_service.dart` | FCM permissions, token registration, foreground messages, notification taps |
| `lib/repositories/task_local_store.dart` | SQLite cache, pending operation queue, and cloud reconciliation |
| `functions/index.js` | Push on task creation and cleanup of invalid device tokens |
| `firestore.rules` | Per-user access to profile, tasks, categories, and device tokens |
| `lib/services/ad_service.dart` | Test banner/interstitial IDs and loading lifecycle |
| `lib/presentation/advice_screen.dart` | REST request, loading/error/empty states, quote list |
| `lib/presentation/planner_screen.dart` | Due-date grouping and nested date route |
| `lib/presentation/insights_screen.dart` | Task progress statistics |
| `lib/presentation/profile_screen.dart` | Account summary |
| `lib/l10n/app_strings.dart` | UI strings in French, English, and Arabic |
| `DEMO_GUIDE.md` | End-to-end setup and presentation walkthrough |

