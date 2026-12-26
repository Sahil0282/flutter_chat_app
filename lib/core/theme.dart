import 'package:material_ui/material_ui.dart';

/// Accent colours offered in Settings. Light themes put white text on the
/// accent; dark themes use a lighter accent with dark text. Every pair passes
/// WCAG AA (4.5:1) for body text.
enum NatterAccent {
  persimmon(
    'Persimmon',
    Color(0xFFC2410C),
    Color(0xFFFB8A5B),
    Color(0xFF2A1205),
  ),
  lagoon('Lagoon', Color(0xFF0F766E), Color(0xFF5EEAD4), Color(0xFF042F2C)),
  iris('Iris', Color(0xFF5B45D6), Color(0xFFB4A7FF), Color(0xFF1A1240)),
  moss('Moss', Color(0xFF4D7C0F), Color(0xFFA3D65C), Color(0xFF1A2905));

  const NatterAccent(this.label, this.light, this.dark, this.onDark);

  final String label;
  final Color light;
  final Color dark;
  final Color onDark;
}

/// Warm paper-and-ink neutrals.
class _Neutrals {
  const _Neutrals({
    required this.canvas,
    required this.surface,
    required this.container,
    required this.containerHigh,
    required this.outline,
    required this.ink,
    required this.muted,
  });

  final Color canvas;
  final Color surface;
  final Color container;
  final Color containerHigh;
  final Color outline;
  final Color ink;
  final Color muted;

  static const light = _Neutrals(
    canvas: Color(0xFFF7F4EF),
    surface: Color(0xFFFFFFFF),
    container: Color(0xFFEFEAE3),
    containerHigh: Color(0xFFE6E0D7),
    outline: Color(0xFFD9D2C7),
    ink: Color(0xFF1C1B19),
    muted: Color(0xFF67625A),
  );

  static const dark = _Neutrals(
    canvas: Color(0xFF121110),
    surface: Color(0xFF1B1A18),
    container: Color(0xFF262421),
    containerHigh: Color(0xFF302D29),
    outline: Color(0xFF3A3733),
    ink: Color(0xFFEDE9E3),
    muted: Color(0xFFA59F95),
  );
}

/// Chat-specific colours that Material's scheme has no slot for.
@immutable
class ChatPalette extends ThemeExtension<ChatPalette> {
  const ChatPalette({
    required this.ownBubble,
    required this.onOwnBubble,
    required this.otherBubble,
    required this.onOtherBubble,
    required this.muted,
    required this.online,
  });

  final Color ownBubble;
  final Color onOwnBubble;
  final Color otherBubble;
  final Color onOtherBubble;
  final Color muted;
  final Color online;

  static ChatPalette of(BuildContext context) =>
      Theme.of(context).extension<ChatPalette>()!;

  @override
  ChatPalette copyWith({
    Color? ownBubble,
    Color? onOwnBubble,
    Color? otherBubble,
    Color? onOtherBubble,
    Color? muted,
    Color? online,
  }) => ChatPalette(
    ownBubble: ownBubble ?? this.ownBubble,
    onOwnBubble: onOwnBubble ?? this.onOwnBubble,
    otherBubble: otherBubble ?? this.otherBubble,
    onOtherBubble: onOtherBubble ?? this.onOtherBubble,
    muted: muted ?? this.muted,
    online: online ?? this.online,
  );

  @override
  ChatPalette lerp(ChatPalette? other, double t) {
    if (other == null) return this;
    return ChatPalette(
      ownBubble: Color.lerp(ownBubble, other.ownBubble, t)!,
      onOwnBubble: Color.lerp(onOwnBubble, other.onOwnBubble, t)!,
      otherBubble: Color.lerp(otherBubble, other.otherBubble, t)!,
      onOtherBubble: Color.lerp(onOtherBubble, other.onOtherBubble, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      online: Color.lerp(online, other.online, t)!,
    );
  }
}

abstract final class NatterTheme {
  static const String bodyFont = 'Figtree';
  static const String displayFont = 'BricolageGrotesque';

  static ThemeData build(Brightness brightness, NatterAccent accent) {
    final isDark = brightness == Brightness.dark;
    final n = isDark ? _Neutrals.dark : _Neutrals.light;
    final primary = isDark ? accent.dark : accent.light;
    final onPrimary = isDark ? accent.onDark : Colors.white;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: Color.alphaBlend(
        primary.withValues(alpha: isDark ? 0.22 : 0.12),
        n.surface,
      ),
      onPrimaryContainer: n.ink,
      secondary: primary,
      onSecondary: onPrimary,
      tertiary: primary,
      onTertiary: onPrimary,
      error: isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C),
      onError: isDark ? const Color(0xFF3B0712) : Colors.white,
      surface: n.canvas,
      onSurface: n.ink,
      onSurfaceVariant: n.muted,
      surfaceContainerLowest: n.surface,
      surfaceContainerLow: n.surface,
      surfaceContainer: n.container,
      surfaceContainerHigh: n.containerHigh,
      surfaceContainerHighest: n.containerHigh,
      outline: n.outline,
      outlineVariant: n.outline,
      inverseSurface: n.ink,
      onInverseSurface: n.canvas,
      inversePrimary: isDark ? accent.light : accent.dark,
      shadow: Colors.black,
      scrim: Colors.black,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: bodyFont,
      scaffoldBackgroundColor: n.canvas,
      splashFactory: InkSparkle.splashFactory,
    );

    final text = base.textTheme.apply(bodyColor: n.ink, displayColor: n.ink);
    TextStyle display(TextStyle? s, double size, {double tracking = -0.4}) =>
        (s ?? const TextStyle()).copyWith(
          fontFamily: displayFont,
          fontSize: size,
          fontWeight: FontWeight.w700,
          letterSpacing: tracking,
          height: 1.1,
        );

    return base.copyWith(
      textTheme: text.copyWith(
        displaySmall: display(text.displaySmall, 34, tracking: -0.8),
        headlineMedium: display(text.headlineMedium, 28, tracking: -0.6),
        headlineSmall: display(text.headlineSmall, 23, tracking: -0.4),
        titleLarge: display(text.titleLarge, 20, tracking: -0.2),
        titleMedium: text.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        bodyLarge: text.bodyLarge?.copyWith(fontSize: 15.5, height: 1.4),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 14.5, height: 1.4),
        labelLarge: text.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          letterSpacing: 0.1,
        ),
      ),
      extensions: [
        ChatPalette(
          ownBubble: primary,
          onOwnBubble: onPrimary,
          otherBubble: n.container,
          onOtherBubble: n.ink,
          muted: n.muted,
          online: isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D),
        ),
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: n.canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: n.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: display(
          text.titleLarge,
          20,
          tracking: -0.2,
        ).copyWith(color: n.ink),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: n.container,
        hintStyle: TextStyle(color: n.muted),
        labelStyle: TextStyle(color: n.muted),
        floatingLabelStyle: TextStyle(color: primary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontWeight: FontWeight.w600,
            fontSize: 15.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          foregroundColor: n.ink,
          side: BorderSide(color: n.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: n.muted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(color: n.outline, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: n.ink,
        contentTextStyle: TextStyle(
          color: n.canvas,
          fontFamily: bodyFont,
          fontSize: 14.5,
        ),
        actionTextColor: isDark ? accent.light : accent.dark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: n.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: n.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: n.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: n.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: n.ink,
          foregroundColor: n.muted,
          side: BorderSide(color: n.outline),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionColor: primary.withValues(alpha: 0.28),
        selectionHandleColor: primary,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(n.muted.withValues(alpha: 0.4)),
        radius: const Radius.circular(8),
        thickness: const WidgetStatePropertyAll(6),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: n.ink,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: TextStyle(color: n.canvas, fontSize: 13),
      ),
      focusColor: primary.withValues(alpha: 0.14),
    );
  }
}
