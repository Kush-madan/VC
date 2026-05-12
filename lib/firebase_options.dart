// STUB FILE — replace by running: flutterfire configure
// See README.md > Firebase Setup section for full instructions.
// After running flutterfire configure, delete this file and use the generated one.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.windows:
        return windows;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAZza0B2QqGF4-TKRcuSBOkZ5_MDHlYoXg',
    appId: '1:307550219772:web:f68c99e85327b065d4d679',
    messagingSenderId: '307550219772',
    projectId: 'volunteer-connect-e1f1e',
    authDomain: 'volunteer-connect-e1f1e.firebaseapp.com',
    storageBucket: 'volunteer-connect-e1f1e.firebasestorage.app',
    measurementId: 'G-0X1PEDJ3FJ',
  );

  // ── Replace every value below with your own Firebase project config ──────

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyABMg1Y3JVu6QNS5uO9OQihyBsKUrVEvFA',
    appId: '1:307550219772:android:7c751f48396d3257d4d679',
    messagingSenderId: '307550219772',
    projectId: 'volunteer-connect-e1f1e',
    storageBucket: 'volunteer-connect-e1f1e.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyABgubaial8wPaJAxmiQLh_zmsmSlmNRkc',
    appId: '1:307550219772:ios:8eccb2ffc9889987d4d679',
    messagingSenderId: '307550219772',
    projectId: 'volunteer-connect-e1f1e',
    storageBucket: 'volunteer-connect-e1f1e.firebasestorage.app',
    iosBundleId: 'com.jai.volunteerConnect',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAZza0B2QqGF4-TKRcuSBOkZ5_MDHlYoXg',
    appId: '1:307550219772:web:2b90d79c5ab88761d4d679',
    messagingSenderId: '307550219772',
    projectId: 'volunteer-connect-e1f1e',
    authDomain: 'volunteer-connect-e1f1e.firebaseapp.com',
    storageBucket: 'volunteer-connect-e1f1e.firebasestorage.app',
    measurementId: 'G-4EEDZERVS1',
  );

}