import 'package:flutter/foundation.dart';

import 'contact_validators.dart';

/// Trusted emergency contact stored under `users/{uid}/contacts/{contactId}`.
///
/// Kept pure Dart (no Firestore imports) so serialization and validation are
/// straightforward to unit test.
@immutable
class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.ownerUid,
    required this.name,
    required this.phone,
    required this.relationship,
    this.isPrimary = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerUid;
  final String name;
  final String phone;
  final String relationship;
  final bool isPrimary;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Canonical phone value used for duplicate detection and `tel:` dialing.
  String get normalizedPhone => ContactValidators.normalizePhone(phone);

  factory EmergencyContact.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
    required String fallbackOwnerUid,
  }) {
    final ownerUid = (map['ownerUid'] as String?)?.trim();
    return EmergencyContact(
      id: documentId,
      ownerUid:
          (ownerUid != null && ownerUid.isNotEmpty) ? ownerUid : fallbackOwnerUid,
      name: (map['name'] as String?)?.trim() ?? '',
      phone: (map['phone'] as String?)?.trim() ?? '',
      relationship: (map['relationship'] as String?)?.trim() ?? '',
      isPrimary: map['isPrimary'] is bool ? map['isPrimary'] as bool : false,
      createdAt: map['createdAt'] as DateTime?,
      updatedAt: map['updatedAt'] as DateTime?,
    );
  }

  /// Strict field map for creating a new contact. Never includes role fields.
  Map<String, Object?> toCreateMap({
    required Object createdAtValue,
    required Object updatedAtValue,
  }) {
    return {
      'ownerUid': ownerUid,
      'name': name.trim(),
      'phone': phone.trim(),
      'relationship': relationship.trim(),
      'isPrimary': isPrimary,
      'createdAt': createdAtValue,
      'updatedAt': updatedAtValue,
    };
  }

  /// Strict field map for updating editable contact fields only.
  static Map<String, Object?> toUpdateMap({
    required String name,
    required String phone,
    required String relationship,
    required bool isPrimary,
    required Object updatedAtValue,
  }) {
    return {
      'name': name.trim(),
      'phone': phone.trim(),
      'relationship': relationship.trim(),
      'isPrimary': isPrimary,
      'updatedAt': updatedAtValue,
    };
  }

  /// Minimal field map when toggling only the primary flag on another contact.
  static Map<String, Object?> toPrimaryUpdateMap({
    required bool isPrimary,
    required Object updatedAtValue,
  }) {
    return {
      'isPrimary': isPrimary,
      'updatedAt': updatedAtValue,
    };
  }

  EmergencyContact copyWith({
    String? name,
    String? phone,
    String? relationship,
    bool? isPrimary,
    DateTime? updatedAt,
  }) {
    return EmergencyContact(
      id: id,
      ownerUid: ownerUid,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      relationship: relationship ?? this.relationship,
      isPrimary: isPrimary ?? this.isPrimary,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
