/// User-friendly error type for Cloud Firestore profile operations.
class ProfileFailure implements Exception {
  const ProfileFailure(this.message, {this.code});

  final String message;
  final String? code;

  /// Maps Firestore exception codes to clear, actionable messages.
  factory ProfileFailure.fromCode(String code, {String? fallbackMessage}) {
    final message = switch (code) {
      'permission-denied' =>
        'Access denied by Firestore security rules. Please verify rules are published and you are signed in.',
      'not-found' => 'Your user profile document could not be found.',
      'unavailable' ||
      'deadline-exceeded' ||
      'network-request-failed' =>
        'Unable to reach Cloud Firestore. Check your internet connection and try again.',
      'unauthenticated' => 'Please sign in again to access your profile.',
      'invalid-argument' => 'Please enter valid profile details and try again.',
      _ =>
        fallbackMessage?.trim().isNotEmpty == true
            ? fallbackMessage!.trim()
            : 'Could not update your profile right now. Please try again.',
    };

    return ProfileFailure(message, code: code);
  }

  @override
  String toString() => message;
}
