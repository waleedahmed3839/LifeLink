import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/auth_user.dart';
import '../domain/profile_failure.dart';
import '../domain/user_profile.dart';
import '../domain/user_profile_repository.dart';

/// Cloud Firestore implementation of [UserProfileRepository].
///
/// Stores user profiles at `users/{uid}` using Firebase Auth UID as the
/// document ID. Never writes elevated roles or allows client-side changes to
/// `uid`, `email`, `role`, or `createdAt`.
class FirestoreUserProfileRepository implements UserProfileRepository {
  FirestoreUserProfileRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(AppConstants.usersCollection);

  DocumentReference<Map<String, dynamic>> _docRef(String uid) => _users.doc(uid);

  DateTime? _parseTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  UserProfile? _fromSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    if (!snapshot.exists) return null;
    final data = snapshot.data();
    if (data == null) return null;

    return UserProfile.fromMap(
      {
        ...data,
        'createdAt': _parseTimestamp(data['createdAt']),
        'updatedAt': _parseTimestamp(data['updatedAt']),
      },
      fallbackUid: snapshot.id,
    );
  }

  String _normalizeDisplayName(String displayName, String email) {
    final trimmed = displayName.trim();
    if (trimmed.length >= 2) {
      return trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;
    }
    final prefix = email.trim().split('@').first;
    if (prefix.length >= 2) {
      return prefix.length > 80 ? prefix.substring(0, 80) : prefix;
    }
    return 'LifeLink User';
  }

  @override
  Stream<UserProfile?> watchProfile(String uid) {
    return _docRef(uid).snapshots().map(_fromSnapshot).handleError((
      Object error,
    ) {
      if (error is FirebaseException) {
        throw ProfileFailure.fromCode(
          error.code,
          fallbackMessage: error.message,
        );
      }
      throw const ProfileFailure('Unable to load your profile right now.');
    });
  }

  @override
  Future<UserProfile?> getProfile(String uid) async {
    try {
      final snapshot = await _docRef(uid).get();
      return _fromSnapshot(snapshot);
    } on FirebaseException catch (e) {
      throw ProfileFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const ProfileFailure('Unable to load your profile right now.');
    }
  }

  @override
  Future<UserProfile> createProfileIfMissing({
    required String uid,
    required String displayName,
    required String email,
  }) async {
    final doc = _docRef(uid);
    final normalizedEmail = email.trim();
    final normalizedName = _normalizeDisplayName(displayName, normalizedEmail);

    try {
      final existing = await doc.get();
      if (existing.exists) {
        final existingProfile = _fromSnapshot(existing);
        if (existingProfile != null) {
          return existingProfile;
        }
      }

      final profile = UserProfile(
        uid: uid,
        displayName: normalizedName,
        email: normalizedEmail,
        role: UserRole.user,
      );

      await doc.set(
        profile.toCreateMap(
          createdAtValue: FieldValue.serverTimestamp(),
          updatedAtValue: FieldValue.serverTimestamp(),
        ),
      );

      final created = await doc.get();
      return _fromSnapshot(created) ?? profile;
    } on FirebaseException catch (e) {
      throw ProfileFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const ProfileFailure('Unable to create your user profile right now.');
    }
  }

  @override
  Future<void> updateDisplayName({
    required String uid,
    required String displayName,
  }) async {
    final trimmed = displayName.trim();
    if (trimmed.length < 2 || trimmed.length > 80) {
      throw const ProfileFailure('Name must be between 2 and 80 characters.');
    }

    try {
      await _docRef(uid).update(
        UserProfile.toUpdateDisplayNameMap(
          displayName: trimmed,
          updatedAtValue: FieldValue.serverTimestamp(),
        ),
      );
    } on FirebaseException catch (e) {
      throw ProfileFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const ProfileFailure('Unable to update your name right now.');
    }
  }
}
