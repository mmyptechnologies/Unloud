// Generated from Firebase CLI SDK configs for project `unloud-app`.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBCORpHa1Q0XXGDLyaQ5N5DJ0GjyY0zP8U',
    appId: '1:1082929383173:android:4ef2bbd778e0374049596c',
    messagingSenderId: '1082929383173',
    projectId: 'unloud-app',
    storageBucket: 'unloud-app.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBJtOMIIc90nBOF0HtDrE3TKl0alUCKddk',
    appId: '1:1082929383173:ios:70b9b61c339f06e849596c',
    messagingSenderId: '1082929383173',
    projectId: 'unloud-app',
    storageBucket: 'unloud-app.firebasestorage.app',
    iosClientId:
        '1082929383173-3qluq8dcu1klao80jurob998vng7j4hm.apps.googleusercontent.com',
    iosBundleId: 'app.unloud',
  );

  /// Web OAuth Client ID (client_type 3) used as `serverClientId` by
  /// `google_sign_in` v7 on Android.
  static const String googleServerClientId =
      '1082929383173-ol2hkgngjfefmjucpmtllm3s6uconier.apps.googleusercontent.com';
}
