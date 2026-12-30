import 'auth_user.dart';

/// Contract for authentication operations used by controllers and UI.
///
/// Keeping this abstract lets us swap implementations or inject a fake
/// repository in unit and widget tests without touching Firebase.
abstract interface class AuthRepository {
  /// Emits the active [AuthUser] whenever sign-in state changes.
  Stream<AuthUser?> authStateChanges();

  /// Synchronously returns the currently signed-in user, if any.
  AuthUser? get currentUser;

  /// Creates a new standard user account ([UserRole.user]) and sends an email
  /// verification link.
  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
  });

  /// Signs in an existing user using email and password.
  Future<AuthUser> signIn({
    required String email,
    required String password,
  });

  /// Signs out the current user.
  Future<void> signOut();

  /// Sends a Firebase password reset email.
  Future<void> sendPasswordResetEmail(String email);

  /// Resends the email verification link for the signed-in user.
  Future<void> sendEmailVerification();

  /// Reloads the signed-in user profile from Firebase (e.g., after verifying email).
  Future<AuthUser?> reloadUser();
}
