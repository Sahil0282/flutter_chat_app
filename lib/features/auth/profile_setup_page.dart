import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/failures.dart';
import '../../core/validators.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/repositories.dart';
import '../../widgets/common.dart';
import 'auth_gate.dart';
import 'auth_pages.dart';
import 'username_field.dart';

/// Shown to accounts without a username: people who signed up on v1 of the
/// app, or whose sign-up was interrupted before the profile was saved.
class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({super.key, required this.uid, this.existing});

  final String uid;
  final AppUser? existing;

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _username;
  final _status = UsernameStatusController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final signUp = context.read<SignUpState>();
    _error = signUp.error;
    _name = TextEditingController(
      text: signUp.displayName ?? widget.existing?.displayName ?? '',
    );
    _username = TextEditingController(text: signUp.username ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _status.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final profiles = context.read<ProfileRepository>();
    if (!await _status.confirmAvailable(profiles, _username.text)) {
      _form.currentState!.validate();
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await profiles.createProfile(
        uid: widget.uid,
        displayName: _name.text,
        username: _username.text,
      );
      if (mounted) context.read<SignUpState>().clear();
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUpgrade = widget.existing != null;
    return AuthScaffold(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isUpgrade ? 'Natter has a new look' : 'Almost there',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              isUpgrade
                  ? 'People now find each other by username instead of '
                        'email, so your email stays private. Pick yours to '
                        'continue.'
                  : 'Pick the name and username people will see.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Your name'),
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: Validators.displayName,
            ),
            const SizedBox(height: 12),
            UsernameField(controller: _username, status: _status),
            const SizedBox(height: 16),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: TextStyle(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            BusyButton(label: 'Continue', busy: _busy, onPressed: _submit),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                context.read<SignUpState>().clear();
                unawaited(context.read<AuthRepository>().signOut());
              },
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    );
  }
}
