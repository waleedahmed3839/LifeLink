/// Validation and normalization helpers for trusted emergency contacts.
class ContactValidators {
  ContactValidators._();

  static final RegExp _allowedPhoneChars = RegExp(r'^\+?[\d\s\-()]+$');
  static final RegExp _nonDigitOrPlus = RegExp(r'[^\d+]');

  static const List<String> suggestedRelationships = [
    'Family',
    'Friend',
    'Doctor',
    'Neighbor',
    'Colleague',
  ];

  /// Normalizes a phone number by removing spaces, dashes, and parentheses
  /// so duplicates like `+92 300-1234567` and `+923001234567` are detected.
  static String normalizePhone(String phone) {
    final compact = phone.trim().replaceAll(_nonDigitOrPlus, '');
    if (compact.startsWith('+')) {
      return '+${compact.substring(1).replaceAll('+', '')}';
    }
    return compact.replaceAll('+', '');
  }

  /// Extracts digit count ignoring formatting characters.
  static int digitCount(String phone) {
    return phone.replaceAll(RegExp(r'\D'), '').length;
  }

  static String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter a contact name.';
    if (trimmed.length < 2) return 'Name must be at least 2 characters.';
    if (trimmed.length > 80) return 'Name must be 80 characters or fewer.';
    return null;
  }

  static String? validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter a phone number.';
    if (trimmed.length > 25) return 'Phone number is too long.';
    if (!_allowedPhoneChars.hasMatch(trimmed)) {
      return 'Use digits, spaces, hyphens, or a leading + only.';
    }
    final digits = digitCount(trimmed);
    if (digits < 7) return 'Enter at least 7 digits.';
    if (digits > 15) return 'Enter no more than 15 digits.';
    return null;
  }

  static String? validateRelationship(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Please enter a relationship.';
    if (trimmed.length < 2) {
      return 'Relationship must be at least 2 characters.';
    }
    if (trimmed.length > 40) {
      return 'Relationship must be 40 characters or fewer.';
    }
    return null;
  }
}
