import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'data/repositories/firestore_chat_repository.dart';
import 'data/repositories/firestore_profile_repository.dart';
import 'features/settings/settings_controller.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: AppConfig.useEmulator
        ? AppConfig.emulatorOptions
        : DefaultFirebaseOptions.currentPlatform,
  );

  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;
  if (AppConfig.useEmulator) {
    db.useFirestoreEmulator(
      AppConfig.emulatorHost,
      AppConfig.firestoreEmulatorPort,
    );
    await auth.useAuthEmulator(
      AppConfig.emulatorHost,
      AppConfig.authEmulatorPort,
    );
  }

  final settings = await SettingsController.load();

  runApp(
    NatterApp(
      auth: FirebaseAuthRepository(auth),
      profiles: FirestoreProfileRepository(db),
      chats: FirestoreChatRepository(db),
      settings: settings,
    ),
  );
}
