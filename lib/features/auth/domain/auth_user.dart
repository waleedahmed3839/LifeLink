import 'package:flutter/foundation.dart';

/// Application role model.
///
/// Security note:
/// All newly registered accounts default to [UserRole.user]. Users can never
/// choose or self-assign [UserRole.responder] or [UserRole.admin]. Elevated
/// roles will be granted securely via server-verified workflows in later phases.
enum UserRole {
  user('User'),
  responder('Responder'),
  admin('Admin');

  const UserRole(this.label);

  final String label;
}

/// Lightweight authenticated user model decoupled from Firebase SDK types.
@immutable
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.emailVerified,
    this.role = UserRole.user,
  });

  final String uid;
  final String email;
  final String displayName;
  final bool emailVerified;
  final UserRole role;

  /// Friendly name fallback when Firebase `displayName` is blank.
  String get effectiveName {
    final trimmed = displayName.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final prefix = email.split('@').first;
    return prefix.isNotEmpty ? prefix : 'LifeLink User';
  }
}
