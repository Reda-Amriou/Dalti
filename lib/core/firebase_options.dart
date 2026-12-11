import 'package:firebase_core/firebase_core.dart';

/// Firebase project "dalti" (id `dalti-ebf38`), Android app `dz.dalti.dalti`.
/// Used for Firebase Cloud Messaging (push notifications).
///
/// These values are public identifiers, not secrets (the API key is
/// restricted to the Firebase APIs and Android apps by Google).
class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDTfKCJOxEwjS5bkDElFuqusT46loGncQs',
    appId: '1:1060572817813:android:da8e5af85b8a79bd582e9c',
    messagingSenderId: '1060572817813',
    projectId: 'dalti-ebf38',
    storageBucket: 'dalti-ebf38.firebasestorage.app',
  );

  /// The app runs without push notifications if Firebase isn't configured.
  static bool get configured => !android.apiKey.startsWith('TO_FILL');
}
