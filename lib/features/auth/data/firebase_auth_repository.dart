import 'package:firebase_auth/firebase_auth.dart';

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// [AuthRepository] implementation backed by Firebase Authentication.
///
/// All newly created accounts default to [UserRole.user]. No role selection,
/// custom claims, or Firestore writes happen in this phase.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._firebaseAuth);

  final FirebaseAuth _firebaseAuth;

  AuthUser _mapUser(User user) {
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      emailVerified: user.emailVerified,
      role: UserRole.user,
    );
  }

  @override
  Stream<AuthUser?> authStateChanges() {
    return _firebaseAuth.authStateChanges().map(
          (user) => user == null ? null : _mapUser(user),
        );
  }

  @override
  AuthUser? get currentUser {
    final user = _firebaseAuth.currentUser;
    return user == null ? null : _mapUser(user);
  }

  @override
  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Could not create your account. Please try again.');
      }

      final trimmedName = name.trim();
      if (trimmedName.isNotEmpty) {
        await user.updateDisplayName(trimmedName);
      }

      // Send verification email right after account creation.
      if (!user.emailVerified) {
        await user.sendEmailVerification();
      }

      await user.reload();
      final refreshed = _firebaseAuth.currentUser ?? user;
      return _mapUser(refreshed);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code, fallbackMessage: e.message);
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure('Unable to create your account right now.');
    }
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Could not sign in. Please try again.');
      }
      return _mapUser(user);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code, fallbackMessage: e.message);
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure('Unable to sign in right now.');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const AuthFailure('Unable to sign out right now.');
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const AuthFailure(
        'Unable to send the password reset email right now.',
      );
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const AuthFailure('No signed-in account found.');
    }
    if (user.emailVerified) {
      return;
    }

    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const AuthFailure(
        'Unable to send verification email right now. Please try again later.',
      );
    }
  }

  @override
  Future<AuthUser?> reloadUser() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return null;

    try {
      await user.reload();
      final refreshed = _firebaseAuth.currentUser;
      if (refreshed != null && refreshed.emailVerified) {
        await refreshed.getIdToken(true);
      }
      return refreshed == null ? null : _mapUser(refreshed);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromCode(e.code, fallbackMessage: e.message);
    } catch (_) {
      throw const AuthFailure('Unable to refresh your account status right now.');
    }
  }
}
