import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_app/core/constants/app_strings.dart';
import 'package:my_app/features/onboarding/welcome_screen.dart';

Widget _wrap(Widget child) {
  return MaterialApp(home: child);
}

void main() {
  group('WelcomeScreen responsive layout', () {
    testWidgets('renders on common sizes', (WidgetTester tester) async {
      for (final Size size in const [Size(320, 568), Size(390, 844), Size(800, 360)]) {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_wrap(const WelcomeScreen()));
        await tester.pump(const Duration(milliseconds: 1200));
        expect(find.text(AppStrings.getStarted), findsOneWidget);
        expect(find.text(AppStrings.welcomeHeading), findsOneWidget);
        expect(find.byType(Scrollable), findsNothing);
        expect(tester.getRect(find.text(AppStrings.login)).bottom, lessThanOrEqualTo(size.height));
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  });
}
