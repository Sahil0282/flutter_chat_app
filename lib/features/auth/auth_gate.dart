import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/app_user.dart';
import '../../data/repositories/repositories.dart';
import '../../widgets/common.dart';
import '../home/home_shell.dart';
import '../home/presence_scope.dart';
import 'auth_pages.dart';
import 'profile_setup_page.dart';

/// Carries a sign-up across the moment the account exists but the profile
/// does not yet, so the app shows a splash instead of the setup screen, and
/// the setup screen can show the error if claiming the username failed.
class SignUpState extends ChangeNotifier {
  bool _creating = false;
  String? _error;
  String? displayName;
  String? username;

  bool get creating => _creating;
  String? get error => _error;

  void start({required String displayName, required String username}) {
    this.displayName = displayName;
    this.username = username;
    _creating = true;
    _error = null;
    notifyListeners();
  }

  void finish({String? error}) {
    _creating = false;
    _error = error;
    notifyListeners();
  }

  void clear() {
    _creating = false;
    _error = null;
    displayName = null;
    username = null;
    notifyListeners();
  }
}

/// Signed out → sign in / sign up. Signed in → profile gate.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Stream<String?> _uids = context
      .read<AuthRepository>()
      .uidChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: _uids,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        final uid = snapshot.data;
        if (uid == null) return const AuthFlow();
        return ProfileGate(key: ValueKey(uid), uid: uid);
      },
    );
  }
}

/// Waits for the signed-in person's profile; sends v1 accounts and
/// interrupted sign-ups to the username setup screen.
class ProfileGate extends StatefulWidget {
  const ProfileGate({super.key, required this.uid});

  final String uid;

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  late final Stream<AppUser?> _profile = context
      .read<ProfileRepository>()
      .watchUser(widget.uid);

  @override
  Widget build(BuildContext context) {
    final signUp = context.watch<SignUpState>();
    return StreamBuilder<AppUser?>(
      stream: _profile,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Can’t load your profile',
              body: 'Check your connection. Natter will retry on its own.',
              action: OutlinedButton(
                onPressed: () =>
                    unawaited(context.read<AuthRepository>().signOut()),
                child: const Text('Sign out'),
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        final me = snapshot.data;
        if (me == null || me.needsSetup) {
          if (signUp.creating) return const SplashScreen();
          return ProfileSetupPage(uid: widget.uid, existing: me);
        }
        return Provider<AppUser>.value(
          value: me,
          child: const PresenceScope(child: HomeShell()),
        );
      },
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Wordmark(size: 34)));
  }
}
