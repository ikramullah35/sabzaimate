/// Validation helpers shared by the authentication screens.
abstract final class Validators {
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Returns an error message when the full name is invalid.
  static String? name(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Please enter your full name.';
    }
    if (trimmed.length < 2) {
      return 'Please enter a valid name.';
    }
    return null;
  }

  static String? email(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Email address is required.';
    }
    if (!_email.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value) {
    final String v = value ?? '';
    if (v.isEmpty) {
      return 'Password is required.';
    }
    if (v.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final String v = value ?? '';
    if (v.isEmpty) {
      return 'Please confirm your password.';
    }
    if (v != original) {
      return 'Passwords do not match.';
    }
    return null;
  }
}
