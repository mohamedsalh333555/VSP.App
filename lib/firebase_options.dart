// Demo-only Firebase configuration; no production project identifiers.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => android;
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'demo-not-a-real-api-key',
    appId: '1:123456789012:android:0000000000000000',
    messagingSenderId: '123456789012',
    projectId: 'visual-fixture-only',
    storageBucket: 'visual-fixture-only.invalid',
  );
  static const FirebaseOptions ios = android;
  static const FirebaseOptions web = android;
}
