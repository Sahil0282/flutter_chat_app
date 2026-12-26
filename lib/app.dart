import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/repositories/repositories.dart';
import 'features/auth/auth_gate.dart';
import 'features/settings/settings_controller.dart';

/// The app with its dependencies injected, so tests can pass fakes.
class NatterApp extends StatelessWidget {
  const NatterApp({
    super.key,
    required this.auth,
    required this.profiles,
    required this.chats,
    required this.settings,
  });

  final AuthRepository auth;
  final ProfileRepository profiles;
  final ChatRepository chats;
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: auth),
        Provider<ProfileRepository>.value(value: profiles),
        Provider<ChatRepository>.value(value: chats),
        ChangeNotifierProvider<SettingsController>.value(value: settings),
        ChangeNotifierProvider<SignUpState>(create: (_) => SignUpState()),
      ],
      child: Consumer<SettingsController>(
        builder: (context, s, _) => MaterialApp(
          title: 'Natter',
          debugShowCheckedModeBanner: false,
          themeMode: s.themeMode,
          theme: NatterTheme.build(Brightness.light, s.accent),
          darkTheme: NatterTheme.build(Brightness.dark, s.accent),
          home: const AuthGate(),
        ),
      ),
    );
  }
}
