import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/failures.dart';
import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../data/repositories/repositories.dart';
import '../../widgets/common.dart';
import 'auth_gate.dart';
import 'username_field.dart';

/// Switches between signing in and creating an account.
class AuthFlow extends StatefulWidget {
  const AuthFlow({super.key});

  @override
  State<AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<AuthFlow> {
  bool _signUp = false;

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: _signUp
            ? SignUpForm(
                key: const ValueKey('up'),
                onSwitch: () => setState(() => _signUp = false),
              )
            : SignInForm(
                key: const ValueKey('in'),
                onSwitch: () => setState(() => _signUp = true),
              ),
      ),
    );
  }
}

/// Centred column for auth screens; on wide screens a preview of a
/// conversation sits beside it.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final form = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Wordmark(size: 40),
              ),
              const SizedBox(height: 10),
              Text(
                'Small talk, in real time.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 40),
              child,
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 920) return form;
            return Row(
              children: [
                const Expanded(child: _ConversationPreview()),
                Expanded(child: form),
              ],
            );
          },
        ),
      ),
    );
  }
}

class SignInForm extends StatefulWidget {
  const SignInForm({super.key, required this.onSwitch});

  final VoidCallback onSwitch;

  @override
  State<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<SignInForm> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hidden = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthRepository>().signIn(
        email: _email.text,
        password: _password.text,
      );
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final sent = await showDialog<String>(
      context: context,
      builder: (_) => _ResetPasswordDialog(initialEmail: _email.text),
    );
    if (sent != null && mounted) {
      showMessage(
        context,
        'If $sent has an account, a reset link is on its way.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Welcome back', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 20),
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              validator: Validators.email,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: _VisibilityToggle(
                  hidden: _hidden,
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              ),
              obscureText: _hidden,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: Validators.signInPassword,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _forgotPassword,
                child: const Text('Forgot password?'),
              ),
            ),
            _ErrorText(_error),
            const SizedBox(height: 8),
            BusyButton(label: 'Sign in', busy: _busy, onPressed: _submit),
            const SizedBox(height: 24),
            _SwitchPrompt(
              prompt: 'New to Natter?',
              action: 'Create an account',
              onPressed: widget.onSwitch,
            ),
          ],
        ),
      ),
    );
  }
}

class SignUpForm extends StatefulWidget {
  const SignUpForm({super.key, required this.onSwitch});

  final VoidCallback onSwitch;

  @override
  State<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends State<SignUpForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _usernameStatus = UsernameStatusController();
  bool _busy = false;
  bool _hidden = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _usernameStatus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (!await _usernameStatus.confirmAvailable(
      context.read<ProfileRepository>(),
      _username.text,
    )) {
      _form.currentState!.validate();
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthRepository>();
    final profiles = context.read<ProfileRepository>();
    final signUp = context.read<SignUpState>()
      ..start(displayName: _name.text.trim(), username: _username.text.trim());
    String uid;
    try {
      uid = await auth.signUp(email: _email.text, password: _password.text);
    } on AppFailure catch (e) {
      signUp.clear();
      if (mounted) {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
      return;
    }
    // From here this form is gone (the gate shows a splash), so errors are
    // handed to the setup screen through [SignUpState].
    try {
      await profiles.createProfile(
        uid: uid,
        displayName: _name.text,
        username: _username.text,
      );
      signUp.clear();
    } on AppFailure catch (e) {
      signUp.finish(error: e.message);
    } catch (_) {
      signUp.finish(
        error:
            'Your account was created, but saving your '
            'profile failed. Pick a username to finish.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Create your account', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Your name'),
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              validator: Validators.displayName,
            ),
            const SizedBox(height: 12),
            UsernameField(controller: _username, status: _usernameStatus),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(
                labelText: 'Email',
                helperText: 'Only used to sign in. Nobody else sees it.',
              ),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              validator: Validators.email,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: 'At least 8 characters.',
                suffixIcon: _VisibilityToggle(
                  hidden: _hidden,
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              ),
              obscureText: _hidden,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: Validators.password,
            ),
            const SizedBox(height: 16),
            _ErrorText(_error),
            const SizedBox(height: 8),
            BusyButton(
              label: 'Create account',
              busy: _busy,
              onPressed: _submit,
            ),
            const SizedBox(height: 24),
            _SwitchPrompt(
              prompt: 'Already have an account?',
              action: 'Sign in',
              onPressed: widget.onSwitch,
            ),
          ],
        ),
      ),
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail.trim());
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthRepository>().sendPasswordReset(_email.text);
      if (mounted) Navigator.of(context).pop(_email.text.trim());
    } on AppFailure catch (e) {
      // Don't reveal whether an account exists; only show real problems.
      if (e.code == 'user-not-found') {
        if (mounted) Navigator.of(context).pop(_email.text.trim());
        return;
      }
      if (mounted) {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset your password'),
      content: Form(
        key: _form,
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('We’ll email you a link to choose a new one.'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
                onFieldSubmitted: (_) => _send(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                _ErrorText(_error),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _busy ? null : _send,
          child: const Text('Send link'),
        ),
      ],
    );
  }
}

class _VisibilityToggle extends StatelessWidget {
  const _VisibilityToggle({required this.hidden, required this.onPressed});

  final bool hidden;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: hidden ? 'Show password' : 'Hide password',
      icon: Icon(
        hidden ? Icons.visibility_rounded : Icons.visibility_off_rounded,
      ),
      onPressed: onPressed,
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);

  final String? message;

  @override
  Widget build(BuildContext context) {
    final m = message;
    return AnimatedSize(
      duration: const Duration(milliseconds: 180),
      alignment: Alignment.topCenter,
      child: m == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 20,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        m,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SwitchPrompt extends StatelessWidget {
  const _SwitchPrompt({
    required this.prompt,
    required this.action,
    required this.onPressed,
  });

  final String prompt;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          prompt,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        TextButton(onPressed: onPressed, child: Text(action)),
      ],
    );
  }
}

/// A short, staged conversation that plays once beside the auth form on wide
/// screens: the app's one authored motion, shown before anyone signs in.
class _ConversationPreview extends StatefulWidget {
  const _ConversationPreview();

  @override
  State<_ConversationPreview> createState() => _ConversationPreviewState();
}

class _ConversationPreviewState extends State<_ConversationPreview>
    with SingleTickerProviderStateMixin {
  static const _lines = [
    (false, 'are you still up?'),
    (true, 'always. what’s going on'),
    (false, 'found the best ramen place near the station'),
    (true, 'say no more. saturday?'),
    (false, 'saturday 🍜'),
  ];

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_c.forward());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = ChatPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final reduce = MediaQuery.of(context).disableAnimations;
    return Container(
      color: scheme.surfaceContainerLowest,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(48),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < _lines.length; i++)
                _previewBubble(
                  context,
                  own: _lines[i].$1,
                  text: _lines[i].$2,
                  t: reduce
                      ? 1
                      : Curves.easeOutCubic.transform(
                          ((_c.value * _lines.length - i * 0.8) / 1.0).clamp(
                            0.0,
                            1.0,
                          ),
                        ),
                  palette: palette,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _previewBubble(
    BuildContext context, {
    required bool own,
    required String text,
    required double t,
    required ChatPalette palette,
  }) {
    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset((own ? 1 : -1) * 16 * (1 - t), 10 * (1 - t)),
        child: Align(
          alignment: own ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              color: own ? palette.ownBubble : palette.otherBubble,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                color: own ? palette.onOwnBubble : palette.onOtherBubble,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
