# TaskFlow Demonstration Guide

This guide prepares a complete TaskFlow demonstration, from installing dependencies through presenting authentication, task management, localization, notifications, ads, and REST content.

## 1. What the demo covers

The demonstration shows:

1. Email/password sign-up and sign-in, Google sign-in, password reset, and sign-out.
2. A user profile and user-owned Firestore task data.
3. Task creation, editing, completion, deletion, categories, filters, due dates, and reminders.
4. Dashboard statistics, task details, profile, insights, and planner screens.
5. French, English, and Arabic interface language, including Arabic RTL layout.
6. Light, dark, and system themes, saved across app restarts.
7. Foreground and background push notifications, including opening the task from a notification.
8. A REST-powered productivity ideas list and Google test ads.

## 2. Requirements

Install/configure these before the live demo:

- Flutter SDK compatible with the project's Dart constraint in `pubspec.yaml`.
- Android Studio/Android SDK for Android, or Xcode on macOS for iOS.
- Node.js 22 for Cloud Functions; use the Node version required by the Firestore rules test if you also run that separate test suite.
- Firebase CLI, signed in to the Firebase account that owns `taskflow-eb787`.
- A Firebase project with Authentication, Firestore, and Cloud Messaging enabled.
- An Android device or Google Play-enabled emulator, or an iOS device. For reliable push presentation, use an Android device/emulator with Google Play services; iOS push requires a physical device and APNs configuration.
- Internet access for Firebase, the quote API, and ad requests.

## 3. Prepare the Firebase project

### Authentication

In Firebase Console for `taskflow-eb787`:

1. Open **Authentication → Sign-in method**.
2. Enable **Email/Password**.
3. Enable **Google** and select a support email.
4. For Android Google Sign-In, get the local debug fingerprints and add SHA-1 and SHA-256 in Firebase project settings. In PowerShell run:

   ```powershell
   cd android
   .\gradlew signingReport
   cd ..
   ```

   The app package is `com.taskflow.taskflow`. After adding fingerprints, download/update the Android Firebase configuration if Console instructs you to.
5. Confirm the relevant OAuth client configuration is available for the platform you will demonstrate.

### Firestore and rules

1. Confirm the default Firestore database exists.
2. Publish the rules in `firestore.rules`. They allow authenticated users to access only their own profile, task, category, and device-token documents.
3. Do not switch to open test rules for the demonstration.

To deploy rules and the notification function together, install function dependencies and deploy from the repository root:

```sh
npm install --global firebase-tools
firebase login
cd functions
npm install
cd ..
firebase use taskflow-eb787
firebase deploy --only firestore:rules,functions
```

Cloud Functions deployment requires a supported Firebase billing plan. The deployed function runs in `europe-west1` and sends a notification when a task is created.

### Push notifications

**Android:** install/run the app, accept its notification permission prompt, and keep the notification preference enabled in TaskFlow Settings.

**iOS:** upload an APNs authentication key in Firebase Console → Project settings → Cloud Messaging. Use a provisioning profile with push entitlement. The Runner target already has Push Notifications and Remote notifications background mode enabled.

For a convincing background push demo, use two devices or app installs signed into the same TaskFlow account. Put one app in the background, then create a task from the other. The device in the background should receive the push; tapping it should open that task. In the foreground, the app displays a local notification for the incoming FCM message.

### Ads

The repository contains Google's test app IDs and test banner/interstitial unit IDs. These are suitable for development and demo requests. No AdMob account-specific IDs are required for this demo. A banner is placed on the dashboard; an interstitial is considered after every third new task.

## 4. Install and launch

From the repository root:

```sh
flutter pub get
flutter run
```

If launching on a specific device, list available devices and pass its ID:

```sh
flutter devices
flutter run -d <device-id>
```

Allow several seconds for Firebase initialization and the first network requests. If Android cannot create plugin symlinks on Windows, enable Windows Developer Mode and retry from an elevated terminal.

## 5. Suggested presentation walkthrough

### A. Authentication and profile creation

1. Show the sign-in screen and its email/password validation.
2. Use **Create account** and register with a demo email address and password. Choose a password that meets Firebase's minimum length.
3. Point out the confirmation-password validation.
4. After registration, show the dashboard. The app creates/updates `users/{uid}` after authentication.
5. Open the drawer → **Profile** to show the signed-in name/email and account ID.
6. If OAuth is configured, sign out and demonstrate **Continue with Google**. Otherwise, mention that provider is wired into the app and requires a configured OAuth client.
7. From signed-out state, open **Forgot password**, enter the demo email, and show the confirmation message. Avoid exposing a real user's email during a recorded demo.

### B. Task management

1. From the dashboard, show total, completed, overdue, and upcoming counts plus the animated progress bar.
2. Open **Tasks** from bottom navigation.
3. Create a task with a title, description, priority, status, optional category, and due date.
4. Create a category from the drawer → **Categories**, then edit a task and assign that category.
5. Demonstrate title search and the priority/category/due-date filters.
6. Switch among the To do, In progress, and Done tabs.
7. Open a task to show its details and Hero transition. Mark it complete, then reopen it to show status updates.
8. Edit a task and show that a blank title is rejected. Try creating a blank category to show its validator.
9. Delete a disposable demo task and show the confirmation dialog.

### C. Reminder and push notification behavior

1. In Settings, leave notifications enabled and grant the device permission.
2. Create or edit a task with a reminder a few minutes in the future. Explain that this is a **local scheduled reminder** on that device.
3. For the **push** demonstration, make sure the Cloud Function is deployed and the signed-in device token is registered. Put device A in the background; from device B, create a task under the same account.
4. Tap the delivered notification on device A and confirm TaskFlow opens the matching task details screen.
5. Return to Settings and disable notifications. Explain that this removes the registered device token and stops future push registration/reminders for that device.

Local reminders and FCM push notifications are separate paths: local reminders are scheduled by the app on the device; task-created pushes are sent by the trusted Cloud Function.

### D. Navigation, planner, and insights

1. Use bottom navigation to move among Dashboard, Tasks, and Settings.
2. Open the drawer to show Categories, Profile, Planner, Insights, and Productivity Ideas.
3. In Planner, tap a due-date group. The date view opens inside the planner's nested navigator and lists that day's tasks.
4. In Insights, show completion rate, open tasks, and open high-priority tasks.
5. Open task details from a task tile to demonstrate named navigation with user/task arguments.

### E. Language, RTL, and theme

1. In Settings, change the language to French and show that navigation and screen labels update.
2. Change it to Arabic. Confirm the interface direction switches to RTL and controls align appropriately.
3. Select dark mode, then light mode. Optionally choose system mode.
4. Restart the app and verify the selected language and theme are retained.

### F. REST API and ads

1. Open **Productivity Ideas**. The screen loads up to 12 sample quotes from `https://dummyjson.com/quotes` with a loading indicator and a scrollable list.
2. Use refresh to repeat the request. If offline, show the error and retry state.
3. Return to Dashboard and point out the Google test banner (availability may depend on network/device ad serving).
4. Create three new tasks to reach the interstitial point. Close the test ad to return to the app. The code uses Google sample test IDs only.

## 6. Screen checklist

| Screen | How to open it |
| --- | --- |
| Sign in / sign up | App start; toggle the authentication mode |
| Password reset | Forgot password on the authentication screen |
| Dashboard | First bottom navigation item |
| Task list | Tasks bottom navigation item |
| Task details | Tap a task or open it from a task notification |
| Categories | Drawer → Categories |
| Settings | Settings bottom navigation item |
| Profile | Drawer → Profile |
| Planner | Drawer → Planner |
| Planner date details | Tap a date in Planner |
| Insights | Drawer → Insights |
| Productivity ideas | Drawer → Productivity Ideas |

## 7. Troubleshooting during the demo

| Symptom | Check |
| --- | --- |
| Sign-in says provider disabled | Enable Email/Password or Google in Firebase Authentication. |
| Google Sign-In fails on Android | Confirm package name, SHA-1/SHA-256, and OAuth setup match the installed build. |
| Firestore permission denied | Publish `firestore.rules`, ensure a user is signed in, and check that data paths use the current UID. |
| No task-created push | Confirm Cloud Function deployment, billing eligibility, notification permission, Settings toggle, a registered device token, and APNs setup on iOS. |
| Push arrives but tap does not open a task | Confirm the notification includes `userId` and `taskId`, and test while signed into the matching account. |
| Local reminder does not appear | Allow notifications and choose a future time; Android battery policy may delay inexact delivery. |
| Quote screen shows an error | Check internet access and retry the DummyJSON request. |
| Test ad does not appear | Check internet access and wait for an ad request. Interstitial ads are considered only after every third created task. |
| Arabic date or labels look wrong | Confirm Arabic is selected and the app has restarted after dependency/configuration changes. |

## 8. After the demo

- Sign out of any shared demo accounts.
- Delete disposable demo tasks/categories if appropriate.
- Keep Google's test ad IDs in development builds. Never replace them with live IDs in a public demo build unless the AdMob account and release configuration are ready.
- Keep Firebase Admin credentials and FCM server secrets out of source control.
- Run the Flutter and Firestore rules tests in the project's README when a working Flutter/Node environment is available.

