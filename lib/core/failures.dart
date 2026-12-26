/// An error that is safe to show to the person using the app.
class AppFailure implements Exception {
  const AppFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Turns Firebase Auth error codes into plain sentences.
String authMessageFor(String code) {
  switch (code) {
    case 'invalid-email':
      return 'That email doesn’t look right.';
    case 'user-disabled':
      return 'This account has been turned off.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'Email or password is wrong. Check both and try again.';
    case 'email-already-in-use':
      return 'There’s already an account with this email. Try signing in.';
    case 'weak-password':
      return 'Choose a longer password, at least 8 characters.';
    case 'too-many-requests':
      return 'Too many attempts. Wait a minute, then try again.';
    case 'network-request-failed':
      return 'You seem to be offline. Check your connection.';
    case 'operation-not-allowed':
      return 'Email sign-in is turned off for this app.';
    default:
      return 'Something went wrong ($code). Please try again.';
  }
}

/// Turns Firestore error codes into plain sentences.
String dataMessageFor(String code) {
  switch (code) {
    case 'permission-denied':
      return 'You don’t have access to that.';
    case 'unavailable':
      return 'Can’t reach the server. Your changes will sync when you’re back online.';
    case 'not-found':
      return 'That no longer exists.';
    case 'already-exists':
      return 'That already exists.';
    default:
      return 'Something went wrong ($code). Please try again.';
  }
}
