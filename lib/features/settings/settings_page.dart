import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/repositories.dart';
import '../../widgets/common.dart';
import 'settings_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _editName(BuildContext context, AppUser me) async {
    final name = await showDialog<String>(
      context: context,
      useRootNavigator: false,
      builder: (_) => _NameDialog(initial: me.displayName),
    );
    if (name == null || name == me.displayName || !context.mounted) return;
    try {
      await context.read<ProfileRepository>().updateDisplayName(me.uid, name);
    } catch (_) {
      if (context.mounted) showMessage(context, 'Couldn’t save your name.');
    }
  }

  Future<void> _signOut(BuildContext context, AppUser me) async {
    final profiles = context.read<ProfileRepository>();
    final auth = context.read<AuthRepository>();
    Navigator.of(context).popUntil((r) => r.isFirst);
    try {
      await profiles.setPresence(me.uid, online: false);
    } catch (_) {
      // Signing out matters more than the presence flag.
    }
    await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AppUser>();
    final settings = context.watch<SettingsController>();
    final email = context.read<AuthRepository>().currentEmail;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              Row(
                children: [
                  Avatar(user: me, size: 68),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(me.name, style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 2),
                        Text(
                          me.handle,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit name',
                    onPressed: () => _editName(context, me),
                    icon: const Icon(Icons.edit_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    unawaited(
                      Clipboard.setData(ClipboardData(text: me.handle)),
                    );
                    showMessage(context, 'Copied ${me.handle}');
                  },
                  icon: const Icon(Icons.content_copy_rounded, size: 18),
                  label: const Text('Copy my username to share'),
                ),
              ),
              const _SectionTitle('Appearance'),
              Text('Theme', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('System'),
                    icon: Icon(Icons.brightness_auto_rounded),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_rounded),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode_rounded),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (s) =>
                    unawaited(settings.setThemeMode(s.first)),
              ),
              const SizedBox(height: 24),
              Text('Accent', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final accent in NatterAccent.values)
                    _AccentSwatch(
                      accent: accent,
                      selected: accent == settings.accent,
                      onTap: () => unawaited(settings.setAccent(accent)),
                    ),
                ],
              ),
              const _SectionTitle('Account'),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.mail_outline_rounded),
                title: Text(email ?? 'No email'),
                subtitle: const Text('Private. Only used to sign in.'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.logout_rounded,
                  color: theme.colorScheme.error,
                ),
                title: Text(
                  'Sign out',
                  style: TextStyle(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => _signOut(context, me),
              ),
              const _SectionTitle('About'),
              Text(
                'Natter 2.0 · Flutter + Firebase\n'
                'Messages are readable only by the two people in a chat, '
                'enforced by tested Firestore security rules.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              SelectableText(
                AppConfig.repositoryUrl,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 36, bottom: 12),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final NatterAccent accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = dark ? accent.dark : accent.light;
    final onColor = dark ? accent.onDark : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: '${accent.label} accent',
      excludeSemantics: true,
      child: Tooltip(
        message: accent.label,
        child: InkResponse(
          onTap: onTap,
          radius: 30,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? Theme.of(context).colorScheme.onSurface
                    : Colors.transparent,
                width: 2.5,
              ),
            ),
            child: selected ? Icon(Icons.check_rounded, color: onColor) : null,
          ),
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop(_name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Your name'),
      content: Form(
        key: _form,
        child: SizedBox(
          width: 340,
          child: TextFormField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            validator: Validators.displayName,
            onFieldSubmitted: (_) => _save(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
