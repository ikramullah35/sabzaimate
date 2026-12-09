/// Single source of truth for every user-facing string in the app.
///
/// Centralising copy now makes it trivial to add localisation (Urdu, etc.)
/// in a future milestone.
abstract final class AppStrings {
  // Brand
  static const String appName = 'SabziMate';
  static const String tagline = 'Your Shop. Your Hisab. Your SabziMate.';

  // Welcome
  static const String welcomeEyebrow = 'SMART VEGETABLE BUSINESS';
  static const String welcomeHeading =
      'Manage Your Vegetable Business Smartly & Easily.';
  static const String welcomeSubtitle =
      'Sales, udhaar, expenses and stock — all in one simple, beautiful app made for your shop.';
  static const String getStarted = 'Get Started';
  static const String alreadyHaveAccount = 'Already have an account?';
  static const String login = 'Login';

  static const String benefitSales = 'Track Sales & Purchases';
  static const String benefitSalesDetail =
      'See what comes in and goes out every day.';
  static const String benefitUdhaar = 'Manage Udhaar & Expenses';
  static const String benefitUdhaarDetail =
      'Keep customer balances and daily kharcha organised.';
  static const String benefitStock = 'Monitor Stock & Profit';
  static const String benefitStockDetail =
      'Know your stock level and real profit at a glance.';

  // Sign up
  static const String signupTitle = "Let's Get Started";
  static const String signupSubtitle =
      'Create your shop account in a few easy steps.';
  static const String fullNameLabel = 'Full Name';
  static const String fullNameHint = 'e.g. Ali Khan';
  static const String mobileLabel = 'Mobile Number';
  static const String mobileHint = '300 1234567';
  static const String continueText = 'Continue';
  static const String continueWithGoogle = 'Continue with Google';
  static const String haveAccount = 'Already have an account?';
  static const String signUp = 'Sign Up';
  static const String orDivider = 'OR';
  static const String termsPrefix = 'By continuing, you agree to our ';
  static const String termsOfService = 'Terms of Service';
  static const String privacyPolicy = 'Privacy Policy';
  static const String and = ' and ';
  static const String termsSuffix = '.';

  // Login
  static const String loginTitle = 'Welcome Back!';
  static const String loginSubtitle = 'Login to manage your shop.';
  static const String sendOtp = 'Send OTP';
  static const String noAccount = "Don't have an account?";
  static const String continueWithGoogleLogin = 'Continue with Google';

  // OTP
  static const String otpTitle = 'Verify Your Number';
  static const String otpSubtitle =
      'Enter the 6-digit OTP sent to your mobile number.';
  static const String verify = 'Verify';
  static const String resendOtp = 'Resend OTP';
  static const String changeNumber = 'Change mobile number';
  static const String otpSentTo = 'Sent to';
  static const String demoOtpCode = '123456';
  static const String demoOtpBanner =
      'Demo mode — no SMS is sent. Use OTP 123456 to continue.';

  // Generic
  static const String demoGoogleNotice =
      'Google sign-in is not connected yet. This is a UI preview.';
  static const String demoContinueNotice =
      'Demo flow only — authentication is not connected yet.';
  static const String legalNotice =
      'This is placeholder legal copy for the SabziMate prototype. Replace it with your final Terms of Service and Privacy Policy before release.';
  static const String close = 'Close';
  static const String cancel = 'Cancel';
  static const String ok = 'OK';

  // OTP success
  static const String verifiedTitle = 'Verification Successful';
  static const String verifiedMessage =
      'Your mobile number is verified. The SabziMate dashboard will be added in the next milestone.';
  static const String backToWelcome = 'Back to Welcome';
}
