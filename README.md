# SabziMate

A khata (ledger) app for vegetable and fruit shops: sales, udhar, payments,
purchases, suppliers, expenses, waste, daily prices, stock and reports. English
and Urdu, with voice entry. Records are kept on the phone and synced to the
owner's private space in Firestore.

## Setup

1. Install Flutter (Dart SDK as in `pubspec.yaml`) and run `flutter pub get`.
2. Firebase: `android/app/google-services.json` belongs to the Firebase project.
   In the Firebase Console enable **Email/Password** and **Google** under
   Authentication, and create a Cloud Firestore database.
3. Publish the security rules: `firebase deploy --only firestore:rules`.
4. Google sign-in needs the SHA-1 of every signing key in the Firebase Android
   app (`cd android && ./gradlew signingReport`). Download
   `google-services.json` again after adding one.
5. Release signing reads `android/key.properties` and the keystore it names.
   Both are ignored by git; keep a backup outside the project.

## Commands

```
flutter analyze
flutter test
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```

## Layout

- `lib/core`: models, storage, sync, auth, voice parsing, translations
- `lib/features`: one folder per area of the app
- `lib/shared/widgets`: shared forms and record lists
- `firestore.rules`: who may read and write what

Every visible English text needs an entry in
`lib/core/localization/urdu_strings.dart`; a test checks this.
