import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../data/repositories/repositories.dart';

enum UsernameStatus { idle, checking, available, taken, unknown }

/// Checks a username's availability as the person types, debounced so it
/// costs one read per pause rather than one per key.
class UsernameStatusController extends ChangeNotifier {
  UsernameStatus _status = UsernameStatus.idle;
  Timer? _debounce;
  int _ticket = 0;

  UsernameStatus get status => _status;

  void onChanged(ProfileRepository repo, String value) {
    _debounce?.cancel();
    if (Validators.username(value) != null) {
      _set(UsernameStatus.idle);
      return;
    }
    _set(UsernameStatus.checking);
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => unawaited(_check(repo, value)),
    );
  }

  /// Checks right now; used on submit. Returns true when free to claim.
  Future<bool> confirmAvailable(ProfileRepository repo, String value) async {
    _debounce?.cancel();
    await _check(repo, value);
    return _status == UsernameStatus.available ||
        _status == UsernameStatus.unknown;
  }

  String? validate(String? value) =>
      Validators.username(value) ??
      (_status == UsernameStatus.taken ? 'That username is taken.' : null);

  Future<void> _check(ProfileRepository repo, String value) async {
    final ticket = ++_ticket;
    try {
      final free = await repo.isUsernameAvailable(value);
      if (ticket != _ticket) return;
      _set(free ? UsernameStatus.available : UsernameStatus.taken);
    } catch (_) {
      // Offline or similar: let the final write decide.
      if (ticket == _ticket) _set(UsernameStatus.unknown);
    }
  }

  void _set(UsernameStatus status) {
    if (_status == status) return;
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

class UsernameField extends StatelessWidget {
  const UsernameField({
    super.key,
    required this.controller,
    required this.status,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final UsernameStatusController status;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<ProfileRepository>();
    return ListenableBuilder(
      listenable: status,
      builder: (context, _) {
        final s = status.status;
        return TextFormField(
          controller: controller,
          autofocus: autofocus,
          decoration: InputDecoration(
            labelText: 'Username',
            prefixText: '@',
            helperText: switch (s) {
              UsernameStatus.available => '@${controller.text.trim()} is free.',
              _ => 'How friends find you. You can’t change it later.',
            },
            suffixIcon: _StatusIcon(status: s),
          ),
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const [AutofillHints.newUsername],
          textInputAction: TextInputAction.next,
          onChanged: (v) => status.onChanged(repo, v),
          validator: status.validate,
        );
      },
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});

  final UsernameStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final Widget? icon = switch (status) {
      UsernameStatus.checking => const Padding(
        padding: EdgeInsets.all(14),
        child: SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      UsernameStatus.available => Icon(
        Icons.check_circle_rounded,
        color: ChatPalette.of(context).online,
        semanticLabel: 'Available',
      ),
      UsernameStatus.taken => Icon(
        Icons.cancel_rounded,
        color: scheme.error,
        semanticLabel: 'Taken',
      ),
      _ => null,
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      child: icon ?? const SizedBox.shrink(),
    );
  }
}
