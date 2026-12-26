/// Form validators. Each returns `null` when the value is fine, or a short
/// message that says what to fix. The same limits are enforced again in
/// `firebase/firestore.rules`, so a modified client cannot skip them.
abstract final class Validators {
  static final RegExp _username = RegExp(r'^[A-Za-z0-9_.]{3,20}$');
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static const int maxDisplayName = 40;
  static const int maxMessage = 4000;
  static const int minPassword = 8;

  static String? displayName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter the name people will see.';
    if (v.length > maxDisplayName) {
      return 'Keep it under $maxDisplayName characters.';
    }
    return null;
  }

  static String? username(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Pick a username.';
    if (v.length < 3) return 'At least 3 characters.';
    if (v.length > 20) return 'At most 20 characters.';
    if (!_username.hasMatch(v)) {
      return 'Letters, numbers, dots and underscores only.';
    }
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email.';
    if (!_email.hasMatch(v)) return 'That email doesn’t look right.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter a password.';
    if (v.length < minPassword) return 'At least $minPassword characters.';
    return null;
  }

  static String? signInPassword(String? value) {
    if ((value ?? '').isEmpty) return 'Enter your password.';
    return null;
  }

  /// Text that is safe to send: trimmed, not empty, not too long.
  static String? cleanMessage(String raw) {
    final v = raw.trim();
    if (v.isEmpty || v.length > maxMessage) return null;
    return v;
  }

  static String normalizeUsername(String value) => value.trim().toLowerCase();
}
