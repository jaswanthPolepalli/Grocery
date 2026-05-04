import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase configuration options.
///
/// ⚠️  REPLACE these placeholder values with your actual Firebase project config.
///     Get them from: https://console.firebase.google.com/
///     Project Settings → Your apps → Add app (Android/iOS)
///
/// Steps:
/// 1. Create a Firebase project at console.firebase.google.com
/// 2. Add an Android app with package name: com.grocerease.app
/// 3. Add an iOS app with bundle ID: com.grocerease.app
/// 4. Enable Phone Authentication in Firebase Console → Authentication → Sign-in method
/// 5. Copy the config values below
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      default:
        throw UnsupportedError('$defaultTargetPlatform is not supported.');
    }
  }

  // ──────────────────────────────────────────────────────────
  // REPLACE with your actual Firebase Android config
  // ──────────────────────────────────────────────────────────
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR-API-KEY-HERE',
    appId: '1:000000000000:android:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'your-project-id',
    storageBucket: 'your-project-id.appspot.com',
  );

  // ──────────────────────────────────────────────────────────
  // REPLACE with your actual Firebase iOS config
  // ──────────────────────────────────────────────────────────
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR-API-KEY-HERE',
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'your-project-id',
    storageBucket: 'your-project-id.appspot.com',
    iosBundleId: 'com.grocerease.app',
  );

  // ──────────────────────────────────────────────────────────
  // REPLACE with your actual Firebase Web config
  // ──────────────────────────────────────────────────────────
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'YOUR-API-KEY-HERE',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'your-project-id',
    storageBucket: 'your-project-id.appspot.com',
    authDomain: 'your-project-id.firebaseapp.com',
  );

  // ──────────────────────────────────────────────────────────
  // REPLACE with your actual Firebase macOS config
  // ──────────────────────────────────────────────────────────
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'YOUR-API-KEY-HERE',
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'your-project-id',
    storageBucket: 'your-project-id.appspot.com',
    iosBundleId: 'com.grocerease.app',
  );
}
