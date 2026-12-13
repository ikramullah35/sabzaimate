import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_app/core/navigation/app_routes.dart';
import 'package:my_app/core/services/firebase_email_auth_service.dart';
import 'package:my_app/features/authentication/login_screen.dart';
import 'package:my_app/features/authentication/signup_screen.dart';

FirebaseEmailAuthService _mockService({MockUser? user}) {
  return FirebaseEmailAuthService(
    auth: MockFirebaseAuth(mockUser: user),
  );
}

/// Wraps a screen inside a navigator so popUntil/pushNamed have a real stack.
Widget _wrapWithNav(Widget Function(BuildContext) builder) {
  return MaterialApp(
    onGenerateRoute: (RouteSettings s) {
      if (s.name == AppRoutes.verifyEmail) {
        return MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Verify Email Screen')),
        );
      }
      if (s.name == AppRoutes.login) {
        return MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Login Screen')),
        );
      }
      return null;
    },
    home: Builder(
      builder: (BuildContext ctx) => Scaffold(
        body: ElevatedButton(
          onPressed: () => Navigator.of(ctx).push<void>(
            MaterialPageRoute<void>(builder: builder),
          ),
          child: const Text('Open Screen'),
        ),
      ),
    ),
  );
}

void main() {
  // ── LoginScreen ──────────────────────────────────────────────────────────

  group('LoginScreen', () {
    testWidgets('renders all key widgets', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: LoginScreen(authService: _mockService()),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back!'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Login'), findsWidgets);
    });

    testWidgets('shows validation errors on empty submit', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: LoginScreen(authService: _mockService()),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Login').first);
      await tester.pumpAndSettle();

      expect(find.text('Email address is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
    });

    testWidgets('shows invalid email error', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: LoginScreen(authService: _mockService()),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('loginEmailField')), 'notanemail');
      await tester.tap(find.text('Login').first);
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid email address.'), findsOneWidget);
    });

    testWidgets('shows password too short error', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: LoginScreen(authService: _mockService()),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('loginEmailField')), 'ali@example.com');
      await tester.enterText(find.byKey(const Key('loginPasswordField')), '123');
      await tester.tap(find.text('Login').first);
      await tester.pumpAndSettle();

      expect(find.text('Password must be at least 6 characters.'), findsOneWidget);
    });

    testWidgets('signs in with valid credentials and pops back', (WidgetTester tester) async {
      final MockUser user = MockUser(
        uid: 'uid1',
        email: 'ali@example.com',
        isEmailVerified: true,
      );
      await tester.pumpWidget(_wrapWithNav(
        (_) => LoginScreen(authService: _mockService(user: user)),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Screen'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('loginEmailField')), 'ali@example.com');
      await tester.enterText(find.byKey(const Key('loginPasswordField')), 'Secret123');
      await tester.tap(find.text('Login').first);
      await tester.pumpAndSettle();

      // popUntil(isFirst) returns to the home scaffold — login form is gone.
      expect(find.text('Welcome Back!'), findsNothing);
      expect(find.text('Open Screen'), findsOneWidget);
    });

    testWidgets('forgot password requires a valid email first', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: LoginScreen(authService: _mockService()),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Forgot Password?'));
      await tester.pumpAndSettle();

      expect(
        find.text('Enter your email address first, then tap Forgot Password.'),
        findsOneWidget,
      );
    });

    testWidgets('password visibility toggle works', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: LoginScreen(authService: _mockService()),
      ));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.visibility), findsOneWidget);
    });
  });

  // ── SignupScreen ─────────────────────────────────────────────────────────

  group('SignupScreen', () {
    // Signup form is tall; use a larger surface so the button is reachable.
    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
    });

    testWidgets('renders all key widgets', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MaterialApp(
        home: SignupScreen(authService: _mockService()),
      ));
      await tester.pumpAndSettle();

      expect(find.text("Let's Get Started"), findsOneWidget);
      expect(find.text('Full Name'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
    });

    testWidgets('shows validation errors on empty submit', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MaterialApp(
        home: SignupScreen(authService: _mockService()),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your full name.'), findsOneWidget);
      expect(find.text('Email address is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
    });

    testWidgets('shows password mismatch error', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MaterialApp(
        home: SignupScreen(authService: _mockService()),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('signupNameField')), 'Ali Khan');
      await tester.enterText(find.byKey(const Key('signupEmailField')), 'ali@example.com');
      await tester.enterText(find.byKey(const Key('signupPasswordField')), 'Secret123');
      await tester.enterText(find.byKey(const Key('signupConfirmField')), 'Different1');
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match.'), findsOneWidget);
    });

    testWidgets('signs up with valid data and navigates to verify email', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final MockUser user = MockUser(
        uid: 'uid2',
        email: 'newuser@example.com',
        isEmailVerified: false,
      );
      await tester.pumpWidget(_wrapWithNav(
        (_) => SignupScreen(authService: _mockService(user: user)),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Screen'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('signupNameField')), 'Ali Khan');
      await tester.enterText(find.byKey(const Key('signupEmailField')), 'newuser@example.com');
      await tester.enterText(find.byKey(const Key('signupPasswordField')), 'Secret123');
      await tester.enterText(find.byKey(const Key('signupConfirmField')), 'Secret123');
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      // pushNamedAndRemoveUntil(verifyEmail) → our stub route renders this text.
      expect(find.text('Verify Email Screen'), findsOneWidget);
      expect(find.text("Let's Get Started"), findsNothing);
    });
  });
}
