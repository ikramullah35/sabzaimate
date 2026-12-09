/// Named routes used across the authentication milestone.
abstract final class AppRoutes {
  static const String welcome = '/';
  static const String signup = '/signup';
  static const String login = '/login';
  static const String otp = '/verify-otp';
}

/// Why the user is verifying a number.
enum OtpPurpose {
  signup,
  login,
}

/// Arguments passed from Sign Up / Login to the OTP screen.
class OtpArgs {
  const OtpArgs({
    required this.mobileNumber,
    required this.purpose,
    this.fullName,
  });

  final String mobileNumber;
  final OtpPurpose purpose;
  final String? fullName;

  String get purposeLabel =>
      purpose == OtpPurpose.signup ? 'Create account' : 'Login';
}
