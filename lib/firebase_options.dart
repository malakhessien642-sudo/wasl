import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

// These values are public client identifiers (not secrets).
// They are replaced with the real Firebase project values.
// While apiKey is 'REPLACE', the app runs in local demo mode.
const _web = FirebaseOptions(
  apiKey: 'AIzaSyChxCMp4UHhgFyvUoqC3JexvDeXLfvCUNU',
  appId: '1:359782412021:web:661164f740bf57720b5fbc',
  messagingSenderId: '359782412021',
  projectId: 'wasl-cf880',
  authDomain: 'wasl-cf880.firebaseapp.com',
  storageBucket: 'wasl-cf880.firebasestorage.app',
);

const _android = FirebaseOptions(
  apiKey: 'AIzaSyChxCMp4UHhgFyvUoqC3JexvDeXLfvCUNU',
  appId: '1:359782412021:android:f3c8d5e269f998f10b5fbc',
  messagingSenderId: '359782412021',
  projectId: 'wasl-cf880',
  storageBucket: 'wasl-cf880.firebasestorage.app',
);

FirebaseOptions get currentOptions => kIsWeb ? _web : _android;
bool get firebaseConfigured => currentOptions.apiKey != 'REPLACE' && currentOptions.projectId != 'REPLACE';
