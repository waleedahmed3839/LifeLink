import 'package:flutter_test/flutter_test.dart';

import 'package:lifelink/features/auth/domain/auth_failure.dart';
import 'package:lifelink/features/auth/domain/auth_user.dart';
import 'package:lifelink/features/auth/presentation/auth_validators.dart';

void main() {
  group('AuthValidators', () {
    test('validates name correctly', () {
      expect(AuthValidators.validateName(''), isNotNull);
      expect(AuthValidators.validateName('A'), isNotNull);
      expect(AuthValidators.validateName('Waleed Ahmed'), isNull);
    });

    test('validates email correctly', () {
      expect(AuthValidators.validateEmail(''), isNotNull);
      expect(AuthValidators.validateEmail('not-an-email'), isNotNull);
      expect(AuthValidators.validateEmail('user@lifelink.app'), isNull);
    });

    test('validates password and confirmation', () {
      expect(AuthValidators.validateNewPassword('12345'), isNotNull);
      expect(AuthValidators.validateNewPassword('123456'), isNull);
      expect(
        AuthValidators.validateConfirmPassword('abcdef', '123456'),
        isNotNull,
      );
      expect(
        AuthValidators.validateConfirmPassword('123456', '123456'),
        isNull,
      );
    });
  });

  group('AuthFailure', () {
    test('maps Firebase Auth codes to friendly messages', () {
      expect(
        AuthFailure.fromCode('invalid-credential').message,
        contains('Incorrect email or password'),
      );
      expect(
        AuthFailure.fromCode('email-already-in-use').message,
        contains('already exists'),
      );
      expect(
        AuthFailure.fromCode('network-request-failed').message,
        contains('Network error'),
      );
    });
  });

  group('AuthUser', () {
    test('defaults new users to UserRole.user', () {
      const user = AuthUser(
        uid: '123',
        email: 'member@lifelink.app',
        displayName: '',
        emailVerified: false,
      );
      expect(user.role, UserRole.user);
      expect(user.effectiveName, 'member');
    });
  });
}
