import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_app/core/constants/app_strings.dart';
import 'package:my_app/features/onboarding/welcome_screen.dart';

void main() {
  testWidgets('welcome screen renders key content', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: WelcomeScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.welcomeHeading), findsOneWidget);
    expect(find.text(AppStrings.getStarted), findsOneWidget);
    expect(find.text(AppStrings.benefitSales), findsOneWidget);
    expect(find.text(AppStrings.benefitUdhaar), findsOneWidget);
    expect(find.text(AppStrings.benefitStock), findsOneWidget);
  });

  testWidgets('welcome screen has login link', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: WelcomeScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.login), findsOneWidget);
    expect(find.text(AppStrings.alreadyHaveAccount), findsOneWidget);
  });

  testWidgets('welcome screen has tagline', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: WelcomeScreen()),
    );
    await tester.pumpAndSettle();

    // tagline is rendered uppercased
    expect(find.text(AppStrings.tagline.toUpperCase()), findsOneWidget);
  });
}
