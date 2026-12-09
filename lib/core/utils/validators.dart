/// Validation + phone helpers shared by the authentication screens.
abstract final class Validators {
  static final RegExp _pakMobile = RegExp(r'^3\d{9}$');
  static final RegExp _digitsOnly = RegExp(r'\D');

  /// Removes spaces / dashes and normalises Pakistani formats:
  /// `0300 1234567`, `+92 300 1234567` and `3001234567` all become
  /// `3001234567`.
  static String normalizeMobile(String? value) {
    String digits = (value ?? '').replaceAll(_digitsOnly, '');
    if (digits.startsWith('0092')) {
      digits = digits.substring(4);
    } else if (digits.startsWith('92') && digits.length > 10) {
      digits = digits.substring(2);
    }
    if (digits.startsWith('0') && digits.length > 10) {
      digits = digits.substring(1);
    }
    return digits;
  }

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

  /// Returns an error message when the mobile number is invalid.
  static String? mobile(String? value) {
    final String raw = (value ?? '').trim();
    if (raw.isEmpty) {
      return 'Mobile number is required.';
    }
    final String digits = normalizeMobile(raw);
    if (!_pakMobile.hasMatch(digits)) {
      return 'Enter a valid Pakistani mobile number, e.g. 300 1234567.';
    }
    return null;
  }

  /// Returns an error message when the OTP is not 6 digits.
  static String? otp(String? value) {
    final String digits = (value ?? '').trim();
    if (digits.isEmpty) {
      return 'Please enter the OTP.';
    }
    if (digits.length != 6 || !RegExp(r'^\d{6}$').hasMatch(digits)) {
      return 'Enter the complete 6-digit OTP.';
    }
    return null;
  }

  /// `3001234567` -> `+92 300 1234567`
  static String formatMobile(String value) {
    final String digits = normalizeMobile(value);
    if (digits.length != 10) {
      return '+92 $digits';
    }
    return '+92 ${digits.substring(0, 3)} ${digits.substring(3)}';
  }
}
