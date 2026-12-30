import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_auth_repository.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import '../domain/profile_failure.dart';
import 'user_profile_controller.dart';

/// Provides the [FirebaseAuth] instance.
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

/// Provides the [AuthRepository] implementation.
///
/// Override this provider in tests to supply a fake in-memory repository.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(ref.watch(firebaseAuthProvider));
});

/// Streams authentication state directly from `FirebaseAuth.authStateChanges()`.
final authStateProvider = StreamProvider<AuthUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// UI state for ongoing authentication actions (sign in, sign up, reset, etc.).
@immutable
class AuthActionState {
  const AuthActionState({
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  AuthActionState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return AuthActionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

/// Coordinates authentication actions while keeping Firebase logic out of UI.
class AuthController extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  void clearMessages() {
    if (state.errorMessage != null || state.successMessage != null) {
      state = state.copyWith(clearError: true, clearSuccess: true);
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = const AuthActionState(isLoading: true);
    try {
      await _repository.signIn(email: email, password: password);
      state = const AuthActionState();
      return true;
    } on AuthFailure catch (e) {
      state = AuthActionState(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AuthActionState(isLoading: true);
    try {
      final createdUser = await _repository.signUp(
        name: name,
        email: email,
        password: password,
      );

      // Automatically create the Firestore profile document users/{uid}
      // after registration. Existing documents are never overwritten.
      String? profileWarning;
      try {
        await ref.read(userProfileRepositoryProvider).createProfileIfMissing(
              uid: createdUser.uid,
              displayName: createdUser.effectiveName,
              email: createdUser.email,
            );
      } on ProfileFailure catch (e) {
        profileWarning = e.message;
      }

      // Refresh authStateProvider so the updated displayName is reflected immediately.
      ref.invalidate(authStateProvider);
      state = AuthActionState(
        successMessage: profileWarning == null
            ? 'Account created! Please check your email to verify your account.'
            : 'Account created! Verify your email to continue. Profile sync note: $profileWarning',
      );
      return true;
    } on AuthFailure catch (e) {
      state = AuthActionState(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> signOut() async {
    state = const AuthActionState(isLoading: true);
    try {
      await _repository.signOut();
      state = const AuthActionState();
      return true;
    } on AuthFailure catch (e) {
      state = AuthActionState(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    state = const AuthActionState(isLoading: true);
    try {
      await _repository.sendPasswordResetEmail(email);
      state = AuthActionState(
        successMessage:
            'If an account exists for ${email.trim()}, a password reset link has been sent.',
      );
      return true;
    } on AuthFailure catch (e) {
      state = AuthActionState(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> resendVerificationEmail() async {
    state = const AuthActionState(isLoading: true);
    try {
      await _repository.sendEmailVerification();
      state = const AuthActionState(
        successMessage: 'Verification email sent. Check your inbox and spam folder.',
      );
      return true;
    } on AuthFailure catch (e) {
      state = AuthActionState(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> checkEmailVerified() async {
    state = const AuthActionState(isLoading: true);
    try {
      final user = await _repository.reloadUser();
      if (user != null && user.emailVerified) {
        ref.invalidate(authStateProvider);
        state = const AuthActionState(
          successMessage: 'Email verified! Redirecting to LifeLink...',
        );
        return true;
      }
      state = const AuthActionState(
        errorMessage:
            'Your email is not verified yet. Please click the link in your inbox and try again.',
      );
      return false;
    } on AuthFailure catch (e) {
      state = AuthActionState(errorMessage: e.message);
      return false;
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthActionState>(AuthController.new);
