import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

const bool kUseFirebaseEmulator = bool.fromEnvironment(
  'USE_FIREBASE_EMULATOR',
  defaultValue: false,
);

class FirebaseEmulatorConfig {
  FirebaseEmulatorConfig._();

  static const int authPort = 9099;
  static const int firestorePort = 8080;
  static const int functionsPort = 5001;
  static const String functionsRegion = 'asia-southeast2';

  static String get host {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return '10.0.2.2';
    }
    return 'localhost';
  }

  static bool _defaultConfigured = false;
  static final Set<String> _configuredSecondaryApps = <String>{};

  static Future<void> configureDefaultApp() async {
    if (!kUseFirebaseEmulator || _defaultConfigured) return;
    _defaultConfigured = true;

    final emulatorHost = host;
    await FirebaseAuth.instance.useAuthEmulator(emulatorHost, authPort);
    FirebaseFirestore.instance.useFirestoreEmulator(
      emulatorHost,
      firestorePort,
    );
    FirebaseFunctions.instanceFor(region: functionsRegion)
        .useFunctionsEmulator(emulatorHost, functionsPort);
  }

  static Future<void> configureSecondaryApp(FirebaseApp app) async {
    if (!kUseFirebaseEmulator || _configuredSecondaryApps.contains(app.name)) {
      return;
    }
    _configuredSecondaryApps.add(app.name);

    final emulatorHost = host;
    await FirebaseAuth.instanceFor(app: app).useAuthEmulator(
      emulatorHost,
      authPort,
    );
    FirebaseFirestore.instanceFor(app: app).useFirestoreEmulator(
      emulatorHost,
      firestorePort,
    );
  }
}
