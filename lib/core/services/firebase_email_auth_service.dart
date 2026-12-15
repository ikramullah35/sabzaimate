import 'package:firebase_auth/firebase_auth.dart';

class FirebaseEmailAuthService {
  FirebaseEmailAuthService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<User?> authStateChanges() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  /// Creates the account. The verification email is sent separately with
  /// [resendEmailVerification], so a failed email is not mistaken for a
  /// failed signup.
  Future<UserCredential> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final UserCredential credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    try {
      await credential.user?.updateDisplayName(name.trim());
    } on FirebaseAuthException {
      // The account already exists at this point; a missing display name must
      // not block the user from continuing.
    }
    return credential;
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> resendEmailVerification() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    if (!user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  Future<User?> reloadCurrentUser() async {
    final User? user = _auth.currentUser;
    await user?.reload();
    return _auth.currentUser;
  }

  Future<User> _reauthenticate(String currentPassword) async {
    final User? user = _auth.currentUser;
    final String? email = user?.email;
    if (user == null || email == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: currentPassword),
    );
    return user;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final User user = await _reauthenticate(currentPassword);
    await user.updatePassword(newPassword);
  }

  /// Emails a link to [newEmail]. The login email only changes once the link
  /// is opened.
  Future<void> requestEmailChange({
    required String currentPassword,
    required String newEmail,
  }) async {
    final User user = await _reauthenticate(currentPassword);
    await user.verifyBeforeUpdateEmail(newEmail.trim());
  }

  Future<void> updateDisplayName(String name) async {
    await _auth.currentUser?.updateDisplayName(name.trim());
  }

  Future<void> signOut() => _auth.signOut();

  static String messageForError(Object e) {
    if (e is! FirebaseAuthException) {
      return 'Something went wrong. Please try again.';
    }
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account already exists for this email. Please log in.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-not-found':
        return 'No account found for this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in Firebase Console.';
      case 'no-current-user':
        return 'Your session has expired. Please log in again.';
      case 'expired-action-code':
        return 'This verification link has expired. Please request a new one.';
      case 'invalid-action-code':
        return 'This verification link is invalid. Please request a new one.';
      default:
        final String msg = e.message ?? 'Authentication failed. Please try again.';
        return '${e.code}: $msg';
    }
  }
}
