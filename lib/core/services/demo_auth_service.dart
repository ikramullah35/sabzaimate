/// Development-only authentication stub.
///
/// IMPORTANT: This is **not** a production login system. No SMS is sent and
/// no credentials are stored. It exists solely so the Onboarding /
/// Authentication UI can be exercised end-to-end until a real provider
/// (Firebase Auth, Supabase, etc.) is wired up.
class DemoAuthService {
  const DemoAuthService();

  static const String demoOtp = '123456';
  static const Duration networkDelay = Duration(milliseconds: 900);
  static const bool isDemo = true;

  /// Pretends to request an OTP for [mobileNumber].
  Future<void> requestOtp(String mobileNumber) async {
    await Future<void>.delayed(networkDelay);
  }

  /// Pretends to verify [otp] for [mobileNumber].
  ///
  /// The demo OTP is [demoOtp]. Any other six digit code is rejected.
  Future<bool> verifyOtp({
    required String mobileNumber,
    required String otp,
  }) async {
    await Future<void>.delayed(networkDelay);
    return otp == demoOtp;
  }
}
