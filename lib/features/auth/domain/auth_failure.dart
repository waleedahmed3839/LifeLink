/// User-friendly authentication error decoupled from Firebase exceptions.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});

  final String message;
  final String? code;

  /// Maps Firebase Auth error codes to clear, calm, beginner-friendly text.
  factory AuthFailure.fromCode(String code, {String? fallbackMessage}) {
    final message = switch (code) {
      'invalid-email' => 'Please enter a valid email address.',
      'user-disabled' =>
        'This account has been disabled. Please contact support.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Incorrect email or password. Please try again.',
      'email-already-in-use' =>
        'An account already exists for this email address.',
      'operation-not-allowed' =>
        'Email/Password sign-in is not enabled in Firebase Console.',
      'weak-password' =>
        'Please choose a stronger password (at least 6 characters).',
      'too-many-requests' =>
        'Too many attempts. Please wait a moment and try again.',
      'network-request-failed' =>
        'Network error. Check your internet connection and try again.',
      'requires-recent-login' =>
        'Please sign in again to complete this security action.',
      _ =>
        fallbackMessage?.trim().isNotEmpty == true
            ? fallbackMessage!.trim()
            : 'Authentication failed. Please try again.',
    };

    return AuthFailure(message, code: code);
  }

  @override
  String toString() => message;
}
