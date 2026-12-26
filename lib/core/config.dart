import 'package:firebase_core/firebase_core.dart';

/// Build-time switches, passed with `--dart-define`.
///
/// `flutter run -d chrome --dart-define=USE_EMULATOR=true` runs Natter against
/// the local Firebase Emulator Suite (`firebase emulators:start`), so nothing
/// touches the real project while developing or testing.
abstract final class AppConfig {
  static const bool useEmulator = bool.fromEnvironment('USE_EMULATOR');
  static const String emulatorHost = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: 'localhost',
  );
  static const int authEmulatorPort = 9099;
  static const int firestoreEmulatorPort = 8080;

  /// Options for the emulator. A `demo-` project id tells the Firebase tools
  /// that no real project exists, so the emulators need no login at all.
  static const FirebaseOptions emulatorOptions = FirebaseOptions(
    apiKey: 'demo-key',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'demo-natter',
  );

  static const String repositoryUrl =
      'https://github.com/Sahil0282/flutter_chat_app';
}
