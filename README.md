# Campus Lost & Found

A Flutter and Firebase campus app for reporting, finding, reviewing, and resolving lost items.

## Included features

- Email and password sign-up, login, and logout
- Real-time verified-item feed
- Search by item name
- Filters for lost/found type, category, location, and date
- Photo upload from camera or gallery
- GPS capture with a readable place name and manual location fallback
- Item detail and resolution flow
- Private real-time chat between the poster and another user
- User profile with all submitted reports and their review status
- Admin queue for approving or rejecting reports
- Firestore and Storage security rules plus required Firestore indexes
- Android, iOS, and web project shells

## Backend setup

### 1. Create the Firebase project

1. Open the Firebase Console and create a project.
2. In Authentication, enable the Email/Password provider.
3. Create Cloud Firestore in production mode. Choose the closest region because it cannot be changed later.
4. Upgrade the project to the pay-as-you-go Blaze plan, link a billing account, and create a budget alert. Firebase now requires Blaze for Cloud Storage, although no-cost usage quotas still apply.
5. Create a Cloud Storage bucket.

### 2. Connect this Flutter app

From this folder, run:

```powershell
dart pub global activate flutterfire_cli
firebase login
flutterfire configure
```

Select the Firebase project and the Android, iOS, and web platforms. FlutterFire replaces the placeholder `lib/firebase_options.dart` and adds the native Firebase configuration files.

Current application identifiers:

- Android: `com.example.lost_and_found_app`
- iOS: `com.example.lostAndFoundApp`

Change these identifiers before `flutterfire configure` if this app will be published.

### 3. Deploy the backend rules and indexes

Install the Firebase CLI if `firebase` is not available:

```powershell
npm install -g firebase-tools
firebase login
firebase use --add
firebase deploy --only firestore:rules,firestore:indexes,storage
```

The repository already contains `firebase.json`, `firestore.rules`, `firestore.indexes.json`, and `storage.rules`.

### 4. Create the first admin

1. Run the app and sign up normally with the account that should be an admin.
2. In Firestore, open `users/<that-user-uid>`.
3. Change `role` from `student` to `admin` in the Firebase Console.
4. Sign out and back in so the Admin tab appears.

Admin assignment is intentionally not controlled by a list inside the app. A client-side list would let a modified app grant itself admin access.

### 5. Run and verify

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

For Android, accept the local SDK licenses if Flutter reports that they are missing:

```powershell
flutter doctor --android-licenses
```

Test with two student accounts and one admin account:

1. Student A submits a lost item with a photo and location.
2. The admin approves it.
3. Student B finds it in the feed and starts a chat.
4. Student A marks it as resolved.

## Firestore collections

- `users/{uid}`: name, email, role, createdAt
- `items/{itemId}`: title, description, category, type, imageURL, coordinates, locationName, date, status, verification state, poster identity, createdAt
- `chats/{chatId}`: item and participant summary
- `chats/{chatId}/messages/{messageId}`: sender, text, timestamp

New item reports remain private to their poster and admins until an admin approves them.
