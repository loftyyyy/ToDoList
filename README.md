# To-Do List (Lab Exam 2)

A single-page Flutter To-Do List application backed by Cloud Firestore. Tasks can be created, viewed in real time, edited, marked complete, and deleted from one screen.

## Features

- Add a task and persist `title`, `completed`, and `createdAt` to Firestore.
- Real-time task list using a Firestore `snapshots()` stream, ordered by creation time.
- Edit a task's title and completion status in a modal dialog.
- Tap a task row to toggle completion quickly.
- Delete a task after an explicit confirmation.
- Loading, empty, connection-error, and input-validation states.
- Startup error screen with retry when Firebase initialization fails.
- Responsive single-column layout for phone and wider screens.

## Screenshots

Captured on a POCO F1 running Android 12.

| Task list | Edit task | Delete confirmation |
| --- | --- | --- |
| <img src="docs/screenshots/home.png" width="240" alt="Task list with three tasks"> | <img src="docs/screenshots/edit-task.png" width="240" alt="Edit task dialog with title and completion switch"> | <img src="docs/screenshots/delete-task.png" width="240" alt="Delete task confirmation dialog"> |

## Tech Stack

- Flutter 3.47 / Dart 3.13
- Material 3 widgets
- `firebase_core` for Firebase initialization
- `cloud_firestore` for real-time persistence
- Android target with Google Services Gradle plugin

## Firebase Setup

Existing Firebase configuration is used; do not create a duplicate project or overwrite credentials.

- Firebase project: `todolist-47580`
- Android application ID: `com.example.todolist`
- Flutter options: `lib/firebase_options.dart`
- Android config: `android/app/google-services.json`
- FlutterFire metadata: `firebase.json`
- Google Services plugin: `android/app/build.gradle.kts`
- Internet permission: `android/app/src/main/AndroidManifest.xml`

Firebase is initialized in `lib/main.dart` before the app starts. On failure, the app shows a retry screen instead of a blank window.

The project is configured for Android only. `DefaultFirebaseOptions.currentPlatform` intentionally throws for iOS, web, macOS, Windows, and Linux until those platforms are configured with FlutterFire.

### Firestore rules

The app has no authentication. Firestore access is controlled by the rules configured in the Firebase console. This repository does not include `firestore.rules`; add and commit a restrictive rules file before any non-lab deployment. Do not leave public write access enabled.

## Firestore Data Model

Tasks live in the top-level `tasks` collection. Firestore generates the document ID.

```text
tasks/{taskId}
├── title: string
├── completed: boolean
└── createdAt: timestamp
```

Example document:

```json
{
  "title": "Buy Groceries",
  "completed": false,
  "createdAt": "2026-12-04T01:14:02Z"
}
```

`createdAt` is written with `Timestamp.now()` and `tasks.orderBy('createdAt')` sorts the stream oldest first. A single-field index covers this query automatically.

Missing fields are handled defensively in `Task.fromMap`: a missing title becomes empty, `completed` defaults to `false`, and a missing timestamp falls back to the Unix epoch.

## CRUD Flow

### Create

`_addTask` in `lib/todo_page.dart`:

1. Trims the input and rejects empty or whitespace-only text with a SnackBar.
2. Clears the field immediately. Firestore's local snapshot renders the new row before the server acknowledges it.
3. Writes `title`, `completed: false`, and `createdAt` to the `tasks` collection.
4. Restores the typed title if the write fails and the user has not started another task.

### Read

`_listen` creates the stream:

```dart
_tasks.orderBy('createdAt').snapshots()
```

`StreamBuilder` rebuilds the list on every server or local change. The UI handles four states: stream error with retry, initial loading spinner, empty state, and populated `ListView`.

### Update

- Tapping a task row calls `_toggleTask`, which flips `completed`.
- The pencil button opens `_EditTaskDialog`. Save writes the trimmed title and completion switch value in one `update` call.
- Both paths show a SnackBar if the write fails.

### Delete

`_deleteTask` opens a confirmation dialog. Confirming calls `doc(task.id).delete()`; the same Firestore stream removes the row from the UI.

## Run

Prerequisites: Flutter SDK, Android SDK, and an Android device or emulator.

```bash
flutter pub get
flutter run
```

Analyze and test:

```bash
flutter analyze
flutter test
```

Only Android Firebase options are configured, so pass an Android device ID with `flutter run -d <device-id>` if multiple devices are connected.

## Project Structure

```text
lib/
├── main.dart              App startup, Firebase initialization, theme, startup error UI
├── todo_page.dart         Task screen, CRUD handlers, form, dialogs, and states
├── task.dart              Task model and defensive Firestore parsing
├── app_colors.dart        Shared color palette
└── firebase_options.dart  Generated FlutterFire Android options
test/
└── task_test.dart         Task parsing tests
docs/screenshots/          README screenshots
```

## Known Limitations

- Android only; other platform Firebase options are not generated.
- No user authentication. Production rules must restrict reads and writes.
- No Firestore CRUD integration tests; current automated tests cover model parsing only.
- All tasks are loaded at once; pagination is not implemented.
- Timestamps use the client clock, so device clock drift can affect ordering.
