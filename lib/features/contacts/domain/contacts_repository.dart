import 'emergency_contact.dart';

/// Contract for managing trusted emergency contacts under
/// `users/{uid}/contacts/{contactId}`.
abstract interface class ContactsRepository {
  /// Streams all emergency contacts belonging to [uid], sorted with the
  /// primary contact first and then alphabetically by name.
  Stream<List<EmergencyContact>> watchContacts(String uid);

  /// Creates a new emergency contact. Rejects duplicate phone numbers.
  Future<EmergencyContact> addContact({
    required String uid,
    required String name,
    required String phone,
    required String relationship,
    bool isPrimary = false,
  });

  /// Updates an existing emergency contact. Rejects duplicate phone numbers
  /// belonging to a different contact.
  Future<void> updateContact({
    required String uid,
    required EmergencyContact contact,
    required String name,
    required String phone,
    required String relationship,
    required bool isPrimary,
  });

  /// Marks [contactId] as the sole primary contact for [uid].
  Future<void> setPrimaryContact({
    required String uid,
    required String contactId,
  });

  /// Deletes the contact identified by [contactId] for [uid].
  Future<void> deleteContact({
    required String uid,
    required String contactId,
  });
}
