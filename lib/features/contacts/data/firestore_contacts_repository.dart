import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/contact_failure.dart';
import '../domain/contact_validators.dart';
import '../domain/contacts_repository.dart';
import '../domain/emergency_contact.dart';

/// Cloud Firestore implementation of [ContactsRepository].
///
/// Stores contacts at `users/{uid}/contacts/{contactId}`.
/// Uses client-side sorting (primary first, then name) so no extra composite
/// index is required in Firestore.
class FirestoreContactsRepository implements ContactsRepository {
  FirestoreContactsRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _contactsRef(String uid) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .collection(AppConstants.contactsSubcollection);
  }

  DateTime? _parseTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  EmergencyContact _fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot, {
    required String ownerUid,
  }) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return EmergencyContact.fromMap(
      {
        ...data,
        'createdAt': _parseTimestamp(data['createdAt']),
        'updatedAt': _parseTimestamp(data['updatedAt']),
      },
      documentId: snapshot.id,
      fallbackOwnerUid: ownerUid,
    );
  }

  List<EmergencyContact> _sortContacts(List<EmergencyContact> contacts) {
    final sorted = [...contacts];
    sorted.sort((a, b) {
      if (a.isPrimary != b.isPrimary) {
        return a.isPrimary ? -1 : 1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return sorted;
  }

  void _validateFields({
    required String name,
    required String phone,
    required String relationship,
  }) {
    final nameError = ContactValidators.validateName(name);
    if (nameError != null) {
      throw ContactFailure(nameError, code: 'invalid-argument');
    }
    final phoneError = ContactValidators.validatePhone(phone);
    if (phoneError != null) {
      throw ContactFailure(phoneError, code: 'invalid-argument');
    }
    final relationshipError =
        ContactValidators.validateRelationship(relationship);
    if (relationshipError != null) {
      throw ContactFailure(relationshipError, code: 'invalid-argument');
    }
  }

  @override
  Stream<List<EmergencyContact>> watchContacts(String uid) {
    return _contactsRef(uid).snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => _fromSnapshot(doc, ownerUid: uid))
          .toList();
      return _sortContacts(list);
    }).handleError((Object error) {
      if (error is FirebaseException) {
        throw ContactFailure.fromCode(
          error.code,
          fallbackMessage: error.message,
        );
      }
      throw const ContactFailure('Unable to load emergency contacts.');
    });
  }

  @override
  Future<EmergencyContact> addContact({
    required String uid,
    required String name,
    required String phone,
    required String relationship,
    bool isPrimary = false,
  }) async {
    _validateFields(name: name, phone: phone, relationship: relationship);
    final normalizedNewPhone = ContactValidators.normalizePhone(phone);

    try {
      final collection = _contactsRef(uid);
      final existingSnapshot = await collection.get();

      for (final doc in existingSnapshot.docs) {
        final existingPhone = ContactValidators.normalizePhone(
          (doc.data()['phone'] as String?) ?? '',
        );
        if (existingPhone == normalizedNewPhone) {
          throw const ContactFailure(
            'A contact with this phone number already exists.',
            code: 'already-exists',
          );
        }
      }

      // First saved contact automatically becomes primary for convenience.
      final shouldBePrimary = isPrimary || existingSnapshot.docs.isEmpty;
      final newDoc = collection.doc();
      final contact = EmergencyContact(
        id: newDoc.id,
        ownerUid: uid,
        name: name.trim(),
        phone: phone.trim(),
        relationship: relationship.trim(),
        isPrimary: shouldBePrimary,
      );

      final batch = _firestore.batch();
      if (shouldBePrimary) {
        for (final doc in existingSnapshot.docs) {
          if (doc.data()['isPrimary'] == true) {
            batch.update(
              doc.reference,
              EmergencyContact.toPrimaryUpdateMap(
                isPrimary: false,
                updatedAtValue: FieldValue.serverTimestamp(),
              ),
            );
          }
        }
      }

      batch.set(
        newDoc,
        contact.toCreateMap(
          createdAtValue: FieldValue.serverTimestamp(),
          updatedAtValue: FieldValue.serverTimestamp(),
        ),
      );
      await batch.commit();

      final saved = await newDoc.get();
      return _fromSnapshot(saved, ownerUid: uid);
    } on ContactFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw ContactFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const ContactFailure('Unable to save this contact right now.');
    }
  }

  @override
  Future<void> updateContact({
    required String uid,
    required EmergencyContact contact,
    required String name,
    required String phone,
    required String relationship,
    required bool isPrimary,
  }) async {
    _validateFields(name: name, phone: phone, relationship: relationship);
    final normalizedNewPhone = ContactValidators.normalizePhone(phone);

    try {
      final collection = _contactsRef(uid);
      final existingSnapshot = await collection.get();

      for (final doc in existingSnapshot.docs) {
        if (doc.id == contact.id) continue;
        final existingPhone = ContactValidators.normalizePhone(
          (doc.data()['phone'] as String?) ?? '',
        );
        if (existingPhone == normalizedNewPhone) {
          throw const ContactFailure(
            'Another contact already uses this phone number.',
            code: 'already-exists',
          );
        }
      }

      final batch = _firestore.batch();
      if (isPrimary) {
        for (final doc in existingSnapshot.docs) {
          if (doc.id != contact.id && doc.data()['isPrimary'] == true) {
            batch.update(
              doc.reference,
              EmergencyContact.toPrimaryUpdateMap(
                isPrimary: false,
                updatedAtValue: FieldValue.serverTimestamp(),
              ),
            );
          }
        }
      }

      batch.update(
        collection.doc(contact.id),
        EmergencyContact.toUpdateMap(
          name: name,
          phone: phone,
          relationship: relationship,
          isPrimary: isPrimary,
          updatedAtValue: FieldValue.serverTimestamp(),
        ),
      );
      await batch.commit();
    } on ContactFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw ContactFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const ContactFailure('Unable to update this contact right now.');
    }
  }

  @override
  Future<void> setPrimaryContact({
    required String uid,
    required String contactId,
  }) async {
    try {
      final collection = _contactsRef(uid);
      final existingSnapshot = await collection.get();

      final targetExists = existingSnapshot.docs.any((d) => d.id == contactId);
      if (!targetExists) {
        throw const ContactFailure(
          'This emergency contact could not be found.',
          code: 'not-found',
        );
      }

      final batch = _firestore.batch();
      for (final doc in existingSnapshot.docs) {
        final shouldBePrimary = doc.id == contactId;
        final currentlyPrimary = doc.data()['isPrimary'] == true;
        if (currentlyPrimary != shouldBePrimary) {
          batch.update(
            doc.reference,
            EmergencyContact.toPrimaryUpdateMap(
              isPrimary: shouldBePrimary,
              updatedAtValue: FieldValue.serverTimestamp(),
            ),
          );
        }
      }
      await batch.commit();
    } on ContactFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw ContactFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const ContactFailure('Unable to update primary contact right now.');
    }
  }

  @override
  Future<void> deleteContact({
    required String uid,
    required String contactId,
  }) async {
    try {
      await _contactsRef(uid).doc(contactId).delete();
    } on FirebaseException catch (e) {
      throw ContactFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const ContactFailure('Unable to delete this contact right now.');
    }
  }
}
