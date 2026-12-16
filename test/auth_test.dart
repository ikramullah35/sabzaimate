import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_app/core/navigation/app_routes.dart';
import 'package:my_app/core/services/firebase_email_auth_service.dart';
import 'package:my_app/features/authentication/email_verification_screen.dart';
import 'package:my_app/features/authentication/login_screen.dart';
import 'package:my_app/features/authentication/signup_screen.dart';

class _EmailFailsService extends FirebaseEmailAuthService {
  _EmailFailsService() : super(auth: MockFirebaseAuth());

  @override
  Future<void> resendEmailVerification() async {
    throw FirebaseAuthException(code: 'too-many-requests');
  }
}

class _FakeGoogle extends Fake implements GoogleSignIn {
  _FakeGoogle({this.error});
  final GoogleSignInException? error;
  bool signedOut = false;

  @override
  Future<void> initialize({String? clientId, String? serverClientId, String? nonce, String? hostedDomain}) async {}

  @override
  Future<GoogleSignInAccount> authenticate({List<String> scopeHint = const <String>[]}) async {
    if (error != null) throw error!;
    return _FakeAccount();
  }

  @override
  Future<void> signOut() async => signedOut = true;
}

// ignore: must_be_immutable
class _FakeAccount extends Fake implements GoogleSignInAccount {
  @override
  GoogleSignInAuthentication get authentication => const GoogleSignInAuthentication(idToken: 'token');
}

MockUser _googleUser() => MockUser(
      uid: 'g1',
      email: 'ali@gmail.com',
      isEmailVerified: true,
      providerData: [
        UserInfo.fromJson({'providerId': 'google.com', 'uid': 'g1', 'isAnonymous': false, 'isEmailVerified': true}),
      ],
    );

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
  testWidgets('can log in after leaving the verification screen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final FirebaseEmailAuthService service = _mockService(
      user: MockUser(uid: 'uid1', email: 'ali@example.com'),
    );
    Route<void> route(RouteSettings s) => MaterialPageRoute<void>(
          settings: s,
          builder: (BuildContext ctx) => switch (s.name) {
            AppRoutes.verifyEmail => EmailVerificationScreen(
                email: 'ali@example.com', authService: service),
            AppRoutes.login => LoginScreen(authService: service),
            _ => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(ctx).pushNamed(AppRoutes.login),
                  child: const Text('Gate'),
                ),
              ),
          },
        );
    await tester.pumpWidget(MaterialApp(
      onGenerateRoute: route,
      // Same stack as after signup: verification is the only route.
      onGenerateInitialRoutes: (_) => <Route<void>>[
        route(const RouteSettings(name: AppRoutes.verifyEmail)),
      ],
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Use a different account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gate'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('loginEmailField')), 'ali@example.com');
    await tester.enterText(find.byKey(const Key('loginPasswordField')), 'Secret123');
    await tester.tap(find.text('Login').first);
    await tester.pumpAndSettle();

    expect(service.currentUser, isNotNull);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('Gate'), findsOneWidget);
  });

  test('resend reports an error when nobody is signed in', () {
    expect(
      _mockService().resendEmailVerification(),
      throwsA(isA<FirebaseAuthException>()),
    );
  });

  testWidgets('signup continues and warns when the email cannot be sent',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrapWithNav(
      (_) => SignupScreen(authService: _EmailFailsService()),
    ));
    await tester.tap(find.text('Open Screen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('signupNameField')), 'Ali Khan');
    await tester.enterText(find.byKey(const Key('signupEmailField')), 'ali@example.com');
    await tester.enterText(find.byKey(const Key('signupPasswordField')), 'Secret123');
    await tester.enterText(find.byKey(const Key('signupConfirmField')), 'Secret123');
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Verify Email Screen'), findsOneWidget);
    expect(find.textContaining('verification email was not sent'), findsOneWidget);
  });

  group('Google sign-in', () {
    Future<FirebaseEmailAuthService> tapGoogle(WidgetTester tester, _FakeGoogle google, {bool signup = false}) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final service = FirebaseEmailAuthService(auth: MockFirebaseAuth(mockUser: _googleUser()), google: google);
      await tester.pumpWidget(_wrapWithNav(
        (_) => signup ? SignupScreen(authService: service) : LoginScreen(authService: service),
      ));
      await tester.tap(find.text('Open Screen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      return service;
    }

    for (final signup in [false, true]) {
      testWidgets('signs in and returns to the gate from ${signup ? 'signup' : 'login'}', (tester) async {
        final service = await tapGoogle(tester, _FakeGoogle(), signup: signup);
        expect(service.currentUser?.uid, 'g1');
        expect(find.text('Open Screen'), findsOneWidget);
      });
    }

    testWidgets('closing the picker stays on login without an error', (tester) async {
      final service = await tapGoogle(tester, _FakeGoogle(error: const GoogleSignInException(code: GoogleSignInExceptionCode.canceled)));
      expect(service.currentUser, isNull);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).enabled, isTrue);
    });

    testWidgets('a setup problem reported as canceled is not silent', (tester) async {
      await tapGoogle(tester, _FakeGoogle(error: const GoogleSignInException(code: GoogleSignInExceptionCode.canceled, description: '[16] Account reauth failed.')));
      expect(find.text('Google sign-in failed. Please try again.'), findsOneWidget);
    });

    testWidgets('a failure is shown', (tester) async {
      await tapGoogle(tester, _FakeGoogle(error: const GoogleSignInException(code: GoogleSignInExceptionCode.unknownError)));
      expect(find.text('Google sign-in failed. Please try again.'), findsOneWidget);
    });

    test('logout clears both sessions, and password changes are refused', () async {
      final google = _FakeGoogle();
      final service = FirebaseEmailAuthService(auth: MockFirebaseAuth(signedIn: true, mockUser: _googleUser()), google: google);
      await expectLater(
        service.changePassword(currentPassword: 'x', newPassword: 'Secret123'),
        throwsA(isA<FirebaseAuthException>().having((e) => e.code, 'code', 'google-only-account')),
      );
      await service.signOut();
      expect(service.currentUser, isNull);
      expect(google.signedOut, isTrue);
    });
  });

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
