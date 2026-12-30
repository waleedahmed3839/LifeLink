/// User-friendly error wrapper for trusted emergency contact operations.
class ContactFailure implements Exception {
  const ContactFailure(this.message, {this.code});

  final String message;
  final String? code;

  /// Maps Firestore exception codes to clear, actionable messages.
  factory ContactFailure.fromCode(String code, {String? fallbackMessage}) {
    final message = switch (code) {
      'permission-denied' =>
        'Access denied by Firestore security rules. Make sure your updated '
            'rules are published and your user profile exists.',
      'not-found' => 'This emergency contact could not be found.',
      'already-exists' => 'A contact with this phone number already exists.',
      'unavailable' ||
      'deadline-exceeded' ||
      'network-request-failed' =>
        'Unable to reach Cloud Firestore. Check your internet connection and try again.',
      'unauthenticated' => 'Please sign in again to manage emergency contacts.',
      'invalid-argument' => 'Please check the contact details and try again.',
      _ =>
        fallbackMessage?.trim().isNotEmpty == true
            ? fallbackMessage!.trim()
            : 'Unable to update emergency contacts right now.',
    };

    return ContactFailure(message, code: code);
  }

  @override
  String toString() => message;
}
