import 'package:flutter/foundation.dart';

import 'auth_user.dart';

/// Firestore-backed user profile stored at `users/{uid}`.
///
/// Kept intentionally separate from [AuthUser] so authentication state
/// (managed by Firebase Auth) and profile data (managed by Cloud Firestore)
/// evolve independently.
@immutable
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    this.role = UserRole.user,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final UserRole role;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Parses a role string safely, defaulting any missing or unknown value to
  /// [UserRole.user].
  static UserRole parseRole(Object? rawRole) {
    return switch (rawRole) {
      'responder' => UserRole.responder,
      'admin' => UserRole.admin,
      _ => UserRole.user,
    };
  }

  /// Creates a [UserProfile] from a plain JSON-like map.
  ///
  /// Timestamp fields are expected to be converted to [DateTime] by the data
  /// layer so this domain model stays free of Firestore SDK dependencies.
  factory UserProfile.fromMap(
    Map<String, dynamic> map, {
    required String fallbackUid,
  }) {
    final uid = (map['uid'] as String?)?.trim();
    final displayName = (map['displayName'] as String?)?.trim() ?? '';
    final email = (map['email'] as String?)?.trim() ?? '';

    return UserProfile(
      uid: (uid != null && uid.isNotEmpty) ? uid : fallbackUid,
      displayName: displayName,
      email: email,
      role: parseRole(map['role']),
      createdAt: map['createdAt'] as DateTime?,
      updatedAt: map['updatedAt'] as DateTime?,
    );
  }

  /// Builds the strict field map used when creating a new self-registered
  /// user profile. Role is always forced to `"user"`.
  Map<String, Object?> toCreateMap({
    required Object createdAtValue,
    required Object updatedAtValue,
  }) {
    return {
      'uid': uid,
      'displayName': displayName.trim(),
      'email': email.trim(),
      'role': UserRole.user.name,
      'createdAt': createdAtValue,
      'updatedAt': updatedAtValue,
    };
  }

  /// Builds the strict field map permitted for user self-updates.
  static Map<String, Object?> toUpdateDisplayNameMap({
    required String displayName,
    required Object updatedAtValue,
  }) {
    return {
      'displayName': displayName.trim(),
      'updatedAt': updatedAtValue,
    };
  }

  String get effectiveName {
    final trimmed = displayName.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final prefix = email.split('@').first;
    return prefix.isNotEmpty ? prefix : 'LifeLink User';
  }

  UserProfile copyWith({
    String? displayName,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid,
      displayName: displayName ?? this.displayName,
      email: email,
      role: role,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
