import 'user_profile.dart';

/// Contract for Cloud Firestore user profile operations (`users/{uid}`).
abstract interface class UserProfileRepository {
  /// Streams the profile document for [uid], emitting `null` if it does not exist.
  Stream<UserProfile?> watchProfile(String uid);

  /// Fetches the profile document for [uid], returning `null` if missing.
  Future<UserProfile?> getProfile(String uid);

  /// Creates `users/{uid}` with default role `"user"` only if no document
  /// already exists. Never overwrites existing profiles.
  Future<UserProfile> createProfileIfMissing({
    required String uid,
    required String displayName,
    required String email,
  });

  /// Updates only the permitted user-editable profile fields (`displayName`
  /// and `updatedAt`).
  Future<void> updateDisplayName({
    required String uid,
    required String displayName,
  });
}
