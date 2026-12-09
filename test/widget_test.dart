import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_app/app.dart';
import 'package:my_app/core/constants/app_strings.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const SabziMateApp());
  await tester.pumpAndSettle();
}

/// Taps a text widget, scrolling it into view first so the test works on the
/// default 800x600 test surface.
Future<void> _tapText(WidgetTester tester, String text) async {
  final Finder finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

Future<void> _gotoSignup(WidgetTester tester) async {
  await _pumpApp(tester);
  await _tapText(tester, AppStrings.getStarted);
  await tester.pumpAndSettle();
}

Future<void> _gotoOtpViaLogin(WidgetTester tester) async {
  await _pumpApp(tester);
  await _tapText(tester, AppStrings.login);
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const Key('loginMobileField')),
    '3001234567',
  );
  await _tapText(tester, AppStrings.sendOtp);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1000));
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.text(AppStrings.otpTitle), findsOneWidget);
}

void main() {
  testWidgets('welcome screen renders and opens sign up', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text(AppStrings.welcomeHeading), findsOneWidget);
    expect(find.text(AppStrings.getStarted), findsOneWidget);
    expect(find.text(AppStrings.benefitSales), findsOneWidget);
    expect(find.text(AppStrings.benefitUdhaar), findsOneWidget);
    expect(find.text(AppStrings.benefitStock), findsOneWidget);

    await _tapText(tester, AppStrings.getStarted);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.signupTitle), findsOneWidget);
    expect(find.text(AppStrings.signupSubtitle), findsOneWidget);
  });

  testWidgets('welcome login link opens login screen', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    await _tapText(tester, AppStrings.login);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.loginTitle), findsOneWidget);
    expect(find.text(AppStrings.sendOtp), findsOneWidget);
  });

  testWidgets('sign up validates empty and invalid input', (
    WidgetTester tester,
  ) async {
    await _gotoSignup(tester);

    await _tapText(tester, AppStrings.continueText);
    await tester.pumpAndSettle();

    expect(find.text('Please enter your full name.'), findsOneWidget);
    expect(find.text('Mobile number is required.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('signupNameField')),
      'Ali Khan',
    );
    await tester.enterText(
      find.byKey(const Key('signupMobileField')),
      '12345',
    );
    await _tapText(tester, AppStrings.continueText);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Enter a valid Pakistani mobile number'),
      findsOneWidget,
    );
  });

  testWidgets('valid sign up continues to OTP verification', (
    WidgetTester tester,
  ) async {
    await _gotoSignup(tester);

    await tester.enterText(
      find.byKey(const Key('signupNameField')),
      'Ali Khan',
    );
    await tester.enterText(
      find.byKey(const Key('signupMobileField')),
      '0300 1234567',
    );

    await _tapText(tester, AppStrings.continueText);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(AppStrings.otpTitle), findsOneWidget);
    expect(find.textContaining('Resend OTP in'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('OTP shows an error for a wrong code', (
    WidgetTester tester,
  ) async {
    await _gotoOtpViaLogin(tester);

    await tester.enterText(find.byType(TextField), '111111');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.textContaining('Incorrect OTP'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('demo OTP verifies and returns to welcome', (
    WidgetTester tester,
  ) async {
    await _gotoOtpViaLogin(tester);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text(AppStrings.verifiedTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.backToWelcome));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.welcomeHeading), findsOneWidget);
  });
}
