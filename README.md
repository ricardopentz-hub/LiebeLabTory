# Loop

Loop is a short-video social app for the browser, built with Flutter Web and Firebase. It includes email/password accounts, a vertical video feed, uploads, likes, comments, follows, and creator profiles.

## Requirements

- Flutter 3.44 or newer with Dart 3.12 or newer
- A Firebase project with a registered Web app
- Firebase Authentication (Email/Password), Cloud Firestore, and Cloud Storage enabled

## Run locally

1. Copy `firebase.config.example.json` to `firebase.config.json`.
2. Replace the example values with the Firebase Web app settings from **Project settings → Your apps**.
3. In the Firebase console, enable Email/Password in Authentication and create a Firestore database and Storage bucket.
4. Select your Firebase project in the Firebase CLI, then deploy the included Firestore rules/indexes and Storage rules:

   ```sh
   firebase use --add
   firebase deploy --only firestore,storage
   ```

5. Fetch packages and run the web app:

   ```sh
   flutter pub get
   flutter run -d chrome --dart-define-from-file=firebase.config.json
   ```

`firebase.config.json` is ignored by Git. Firebase configuration is supplied as Dart compile-time defines and no service-account credentials belong in this app.

## Firebase data

- `users/{uid}` stores the account's display name, username, bio, and optional photo URL.
- `usernames/{username}` reserves a normalized username.
- `videos/{videoId}` stores uploaded video metadata; media files live under `videos/{uid}/` in Storage.
- Video likes, comments, followers, and following are stored in subcollections.

The app's upload flow accepts browser-readable video files smaller than 100 MB. Browser playback depends on the viewer's browser supporting the uploaded video's codec.
