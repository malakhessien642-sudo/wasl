# WASL (وصلة)
Community problem-solving app. Flutter, Firebase Auth + Firestore (free Spark plan).
- `firestore.rules`: security rules. `rules_test.js`: emulator tests (run with firebase emulators:exec).
- Firebase web/android config values in `lib/firebase_options.dart` are public client identifiers, not secrets.
- Run in demo mode (no server): `flutter run --dart-define=DEMO=true`
