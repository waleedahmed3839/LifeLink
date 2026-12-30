import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firestore_user_profile_repository.dart';
import '../domain/auth_user.dart';
import '../domain/profile_failure.dart';
import '../domain/user_profile.dart';
import '../domain/user_profile_repository.dart';
import 'auth_controller.dart';

/// Provides the [FirebaseFirestore] instance.
final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

/// Provides the [UserProfileRepository] implementation.
///
/// Override this provider in tests to supply a fake in-memory repository.
final userProfileRepositoryProvider = Provider<UserProfileRepository>((ref) {
  return FirestoreUserProfileRepository(ref.watch(firestoreProvider));
});

/// Streams the signed-in user's Firestore profile (`users/{uid}`).
///
/// Emits `null` when signed out or when no profile document exists yet.
final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final authUser = ref.watch(authStateProvider).asData?.value;
  if (authUser == null) {
    return Stream.value(null);
  }
  return ref.watch(userProfileRepositoryProvider).watchProfile(authUser.uid);
});

/// UI state for Firestore profile actions (initializing or updating name).
@immutable
class ProfileActionState {
  const ProfileActionState({
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;
}

/// Manages user profile updates separately from Firebase Authentication actions.
class UserProfileController extends Notifier<ProfileActionState> {
  @override
  ProfileActionState build() => const ProfileActionState();

  UserProfileRepository get _repository =>
      ref.read(userProfileRepositoryProvider);

  void clearMessages() {
    if (state.errorMessage != null || state.successMessage != null) {
      state = const ProfileActionState();
    }
  }

  /// Ensures a Firestore profile exists for [user] without overwriting any
  /// existing document. Useful for accounts created before Firestore profiles
  /// were added or after a transient network error during sign-up.
  Future<bool> ensureProfileExists(AuthUser user) async {
    state = const ProfileActionState(isLoading: true);
    try {
      await _repository.createProfileIfMissing(
        uid: user.uid,
        displayName: user.effectiveName,
        email: user.email,
      );
      state = const ProfileActionState(
        successMessage: 'Your profile has been synced with Cloud Firestore.',
      );
      return true;
    } on ProfileFailure catch (e) {
      state = ProfileActionState(errorMessage: e.message);
      return false;
    }
  }

  /// Updates only the user's permitted `displayName` field (plus `updatedAt`).
  Future<bool> updateDisplayName({
    required String uid,
    required String displayName,
  }) async {
    state = const ProfileActionState(isLoading: true);
    try {
      await _repository.updateDisplayName(
        uid: uid,
        displayName: displayName,
      );
      state = const ProfileActionState(
        successMessage: 'Display name updated successfully.',
      );
      return true;
    } on ProfileFailure catch (e) {
      state = ProfileActionState(errorMessage: e.message);
      return false;
    }
  }
}

final userProfileControllerProvider =
    NotifierProvider<UserProfileController, ProfileActionState>(
  UserProfileController.new,
);
