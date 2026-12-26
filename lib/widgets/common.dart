import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models/app_user.dart';

/// A round avatar with initials on a colour derived from the user id, so a
/// person keeps the same colour on every screen and every device.
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.user,
    this.size = 44,
    this.showOnline = false,
  });

  final AppUser? user;
  final double size;
  final bool showOnline;

  static Color colorFor(String seed) {
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    // Fixed saturation and lightness keep white initials readable (≥4.5:1).
    return HSLColor.fromAHSL(1, (hash % 360).toDouble(), 0.42, 0.36).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final u = user;
    final online = showOnline && u != null && u.isOnline(DateTime.now());
    final dot = size * 0.28;
    return Semantics(
      label: u == null ? null : '${u.name}${online ? ', online' : ''}',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: u == null
                    ? Theme.of(context).colorScheme.surfaceContainerHigh
                    : colorFor(u.uid),
                shape: BoxShape.circle,
              ),
              child: u == null
                  ? null
                  : Text(
                      u.initials,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: size * 0.38,
                        height: 1,
                      ),
                    ),
            ),
            if (online)
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: dot,
                  height: dot,
                  decoration: BoxDecoration(
                    color: ChatPalette.of(context).online,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      width: 2.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The Natter wordmark: the name set in the display face with a speech-dot.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'Natter',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            'natter',
            style: TextStyle(
              fontFamily: NatterTheme.displayFont,
              fontWeight: FontWeight.w700,
              fontSize: size,
              letterSpacing: -size * 0.04,
              color: color,
              height: 1,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(left: size * 0.06),
            child: Container(
              width: size * 0.26,
              height: size * 0.26,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(size),
                  topRight: Radius.circular(size),
                  bottomRight: Radius.circular(size),
                  bottomLeft: Radius.circular(size * 0.05),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A centred message for empty and error states.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.body,
    this.icon,
    this.action,
  });

  final String title;
  final String body;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 36, color: theme.colorScheme.primary),
                const SizedBox(height: 20),
              ],
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              Text(
                body,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (action != null) ...[const SizedBox(height: 24), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// A filled button that shows a spinner and ignores taps while [busy].
class BusyButton extends StatelessWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        child: busy
            ? SizedBox.square(
                key: const ValueKey('busy'),
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              )
            : Text(label, key: const ValueKey('label')),
      ),
    );
  }
}

void showMessage(BuildContext context, String text, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), action: action));
}
