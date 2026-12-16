import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class FirebaseEmailAuthService {
  FirebaseEmailAuthService({FirebaseAuth? auth, GoogleSignIn? google})
      : _auth = auth ?? FirebaseAuth.instance,
        _google = google ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _google;

  /// GoogleSignIn must be initialized exactly once, so its result is shared by
  /// every instance of this service.
  static final Expando<Future<void>> _googleReady = Expando();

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

  /// Shows the Google account picker and signs in to Firebase with the chosen
  /// account. Returns null if the user closes the picker.
  Future<UserCredential?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        return await _auth.signInWithPopup(
          GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'}),
        );
      }
      await _initGoogle();
      final GoogleSignInAccount account = await _google.authenticate();
      return await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: account.authentication.idToken),
      );
    } on GoogleSignInException catch (e) {
      debugPrint('Google sign-in: ${e.code.name} ${e.description ?? ''}');
      // Android also reports a wrong setup (such as a missing SHA-1) as
      // "canceled", with status 16. Staying silent then looks like a dead button.
      final bool setupProblem = e.description?.contains('[16]') ?? false;
      if (e.code == GoogleSignInExceptionCode.canceled && !setupProblem) return null;
      rethrow;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
          return null;
        case 'invalid-credential':
          // The shared message for this code talks about a wrong password.
          throw FirebaseAuthException(code: 'google-credential-rejected', message: e.message);
        default:
          rethrow;
      }
    }
  }

  Future<void> _initGoogle() async {
    try {
      await (_googleReady[_google] ??= _google.initialize());
    } catch (_) {
      _googleReady[_google] = null; // Let the next tap try again.
      rethrow;
    }
  }

  /// True when the account has no password of its own to change.
  bool get isGoogleOnly {
    final providers = {for (final p in _auth.currentUser?.providerData ?? const <UserInfo>[]) p.providerId};
    return providers.contains('google.com') && !providers.contains('password');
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
    if (isGoogleOnly) {
      throw FirebaseAuthException(code: 'google-only-account');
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

  Future<void> signOut() async {
    final bool usedGoogle =
        _auth.currentUser?.providerData.any((p) => p.providerId == 'google.com') ?? false;
    await _auth.signOut();
    if (!usedGoogle || kIsWeb) return;
    try {
      await _initGoogle();
      await _google.signOut();
    } catch (e) {
      // Firebase has already ended the session; this only clears the
      // remembered Google account.
      debugPrint('Google sign-out: $e');
    }
  }

  static String messageForError(Object e) {
    if (e is GoogleSignInException) {
      if (e.description?.startsWith('No credential available') ?? false) {
        return 'No Google account found. Add one in your phone settings and try again.';
      }
      return switch (e.code) {
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          'Google sign-in is not available. Update Google Play services and try again.',
        _ => 'Google sign-in failed. Please try again.',
      };
    }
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
        return 'This way of signing in is not available right now.';
      case 'google-credential-rejected':
        return 'Google sign-in failed. Please try again.';
      case 'google-only-account':
        return 'You log in with Google, so manage your email and password in your Google account.';
      case 'account-exists-with-different-credential':
        return 'An account already exists for this email. Please log in.';
      case 'popup-blocked':
        return 'Your browser blocked the Google window. Allow pop-ups and try again.';
      case 'no-current-user':
      case 'user-token-expired':
      case 'invalid-user-token':
      case 'requires-recent-login':
        return 'Your session has expired. Please log in again.';
      case 'expired-action-code':
        return 'This verification link has expired. Please request a new one.';
      case 'invalid-action-code':
        return 'This verification link is invalid. Please request a new one.';
      default:
        // Firebase's own text is technical and English only.
        debugPrint('Authentication error ${e.code}: ${e.message}');
        return 'Something went wrong. Please try again.';
    }
  }
}
