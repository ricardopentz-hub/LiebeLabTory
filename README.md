# Loop

Loop is a short-video social app for the browser, built with Flutter Web and Firebase. It includes email/password accounts, a vertical video feed, uploads, likes, comments, follows, and creator profiles.

## Requirements

- Flutter 3.44 or newer with Dart 3.12 or newer
- Java 21 or newer and Firebase CLI for local emulators
- For cloud deployment: a Firebase project with a registered Web app, Email/Password Authentication, Cloud Firestore, and Cloud Storage enabled
- Firebase CLI for deploying Firebase rules and Hosting

## Run locally without a cloud project

Firebase emulators let you develop and exercise sign-up, uploads, feed, and social interactions before creating a cloud project:

1. Copy `firebase.emulator.config.example.json` to `firebase.emulator.config.json`.
2. In one terminal, start Auth, Firestore, and Storage emulators with the included rules:

   ```sh
   npx --yes firebase-tools emulators:start --project demo-loop --only auth,firestore,storage
   ```

3. In another terminal, fetch packages and run the web app:

   ```sh
   flutter pub get
   flutter run -d chrome --dart-define-from-file=firebase.emulator.config.json
   ```

The emulator UI is at `http://localhost:4000`. Emulator data is local and is not deployed to Firebase.

## Connect a cloud Firebase project

1. Sign in at [Firebase Console](https://console.firebase.google.com/) and choose **Add project**. Enter a project name, continue through the prompts, and create the project.
2. From the project overview, choose **Add app** → **Web** (`</>`), register an app name, and finish registration. In **Project settings → Your apps**, copy the Web app configuration.
3. In `firebase.config.example.json`, replace the examples with the matching Web settings:
   - `apiKey` → `FIREBASE_API_KEY`
   - `appId` → `FIREBASE_APP_ID`
   - `messagingSenderId` → `FIREBASE_MESSAGING_SENDER_ID`
   - `projectId` → `FIREBASE_PROJECT_ID`
   - `authDomain` → `FIREBASE_AUTH_DOMAIN`
   - `storageBucket` → `FIREBASE_STORAGE_BUCKET`
4. Save the configured copy as `firebase.config.json`; this local file is Git-ignored.
5. In **Build → Authentication → Sign-in method**, enable **Email/Password**. In **Build → Firestore Database**, create a database. In **Build → Storage**, create the default bucket; follow any billing/plan prompt shown by Firebase.

Select your project and deploy the included Firestore rules/indexes and Storage rules:

```sh
firebase use --add
firebase deploy --only firestore,storage --project YOUR_FIREBASE_PROJECT_ID
```

`firebase.config.json` is ignored by Git. Firebase configuration is supplied as Dart compile-time defines and no service-account credentials belong in this app.

## Deploy to Firebase Hosting

Build the browser app with the same Firebase Web settings and deploy the generated `build/web` directory:

```sh
flutter build web --release --dart-define-from-file=firebase.config.json
firebase deploy --only hosting --project YOUR_FIREBASE_PROJECT_ID
```

`firebase.json` includes the Hosting directory, SPA fallback, and no-cache headers for the app shell and service worker. Never use the emulator configuration for a production build.

For GitHub Actions deployment, add repository secrets under **Settings → Secrets and variables → Actions**:

- `FIREBASE_PROJECT_ID`: the project ID shown in Firebase project settings.
- `FIREBASE_WEB_CONFIG`: the JSON values matching `firebase.config.example.json`.
- `FIREBASE_SERVICE_ACCOUNT`: a project-scoped service account authorized to deploy Hosting.

Then run **Deploy Firebase Hosting** from the Actions tab. Do not commit the service-account key or Web configuration file. The Web config is used by the browser app; the service-account key is private and must only be stored as a GitHub Secret.

## Firebase data

- `users/{uid}` stores the account's display name, username, bio, and optional photo URL.
- `usernames/{username}` reserves a normalized username.
- `videos/{videoId}` stores uploaded video metadata; media files live under `videos/{uid}/` in Storage.
- Video likes, comments, followers, and following are stored in subcollections.

The app's upload flow accepts browser-readable video files smaller than 100 MB. Browser playback depends on the viewer's browser supporting the uploaded video's codec.
