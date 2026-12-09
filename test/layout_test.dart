import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_app/core/constants/app_strings.dart';
import 'package:my_app/core/navigation/app_routes.dart';
import 'package:my_app/core/theme/app_theme.dart';
import 'package:my_app/features/authentication/login_screen.dart';
import 'package:my_app/features/authentication/otp_screen.dart';
import 'package:my_app/features/authentication/signup_screen.dart';
import 'package:my_app/features/onboarding/welcome_screen.dart';

bool _testFontLoaded = false;

Future<void> _loadTestFont() async {
  final Directory? fontDir = _findMaterialFontsDir();
  if (fontDir == null) {
    return;
  }

  final FontLoader loader = FontLoader('Roboto');
  for (final String name in const <String>[
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-black.ttf',
  ]) {
    final File file = File('${fontDir.path}${Platform.pathSeparator}$name');
    if (!file.existsSync()) {
      continue;
    }
    final Uint8List bytes = await file.readAsBytes();
    loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
  _testFontLoaded = true;
}

Directory? _findMaterialFontsDir() {
  final String? root = Platform.environment['FLUTTER_ROOT'];
  if (root != null && root.isNotEmpty) {
    final Directory dir = Directory(
      '$root${Platform.pathSeparator}bin${Platform.pathSeparator}cache'
      '${Platform.pathSeparator}artifacts${Platform.pathSeparator}'
      'material_fonts',
    );
    if (dir.existsSync()) {
      return dir;
    }
  }

  Directory? dir = File(Platform.resolvedExecutable).parent;
  for (int i = 0; i < 8 && dir != null; i++) {
    final Directory candidate = Directory(
      '${dir.path}${Platform.pathSeparator}material_fonts',
    );
    if (candidate.existsSync()) {
      return candidate;
    }
    final Directory artifactsCandidate = Directory(
      '${dir.path}${Platform.pathSeparator}artifacts'
      '${Platform.pathSeparator}material_fonts',
    );
    if (artifactsCandidate.existsSync()) {
      return artifactsCandidate;
    }
    dir = dir.parent;
  }
  return null;
}

ThemeData get _testTheme {
  final ThemeData base = AppTheme.light;
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Roboto'),
  );
}

Widget _wrap(Widget child) {
  return MaterialApp(theme: _testTheme, home: child);
}

Widget _wrapWithInsets(Widget child, EdgeInsets padding) {
  return MaterialApp(
    theme: _testTheme,
    home: Builder(
      builder: (BuildContext context) {
        final MediaQueryData data = MediaQuery.of(context);
        return MediaQuery(
          data: data.copyWith(
            padding: padding,
            viewPadding: padding,
            viewInsets: EdgeInsets.zero,
          ),
          child: child,
        );
      },
    ),
  );
}

Widget _wrapScaled(Widget child, double scale) {
  return MaterialApp(
    theme: _testTheme,
    home: Builder(
      builder: (BuildContext context) {
        return MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child,
        );
      },
    ),
  );
}

const List<Size> _phoneSizes = <Size>[
  Size(320, 480),
  Size(320, 568),
  Size(320, 640),
  Size(360, 640),
  Size(375, 667),
  Size(390, 844),
  Size(414, 896),
  Size(430, 932),
  Size(600, 1024),
  Size(844, 390),
];

const List<Size> _authSizes = <Size>[
  Size(320, 480),
  Size(320, 640),
  Size(390, 844),
  Size(430, 932),
  Size(844, 390),
];

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
}

void _resetViewport(WidgetTester tester) {
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
}

void main() {
  setUpAll(_loadTestFont);

  testWidgets('welcome screen fits every phone size', (
    WidgetTester tester,
  ) async {
    addTearDown(() => _resetViewport(tester));

    for (final Size size in _phoneSizes) {
      _setViewport(tester, size);
      await tester.pumpWidget(_wrap(const WelcomeScreen()));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Welcome screen overflowed at ${size.width}x${size.height}.',
      );
    }
  });

  testWidgets('welcome fits without scrolling on phone screens', (
    WidgetTester tester,
  ) async {
    addTearDown(() => _resetViewport(tester));

    expect(
      _testFontLoaded,
      isTrue,
      reason: 'Roboto could not be loaded; no-scroll results would use Ahem metrics.',
    );

    final Map<Size, EdgeInsets> cases = <Size, EdgeInsets>{
      const Size(320, 480): const EdgeInsets.only(top: 20),
      const Size(320, 568): const EdgeInsets.only(top: 20),
      const Size(360, 640): const EdgeInsets.only(top: 24, bottom: 48),
      const Size(360, 780): const EdgeInsets.only(top: 24, bottom: 44),
      const Size(375, 812): const EdgeInsets.only(top: 44, bottom: 34),
      const Size(390, 844): const EdgeInsets.only(top: 47, bottom: 34),
      const Size(430, 932): const EdgeInsets.only(top: 59, bottom: 34),
    };

    for (final MapEntry<Size, EdgeInsets> entry in cases.entries) {
      final Size size = entry.key;
      final EdgeInsets insets = entry.value;
      _setViewport(tester, size);
      await tester.pumpWidget(_wrapWithInsets(const WelcomeScreen(), insets));
      await tester.pumpAndSettle();

      expect(
        tester.takeException(),
        isNull,
        reason: 'Welcome overflowed at ${size.width}x${size.height}.',
      );

      final ScrollableState scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(
        scrollable.position.maxScrollExtent,
        0,
        reason: 'Welcome should not scroll at ${size.width}x${size.height}.',
      );

      final Rect buttonRect = tester.getRect(find.byType(FilledButton));
      expect(buttonRect.top, greaterThanOrEqualTo(insets.top));
      expect(buttonRect.bottom, lessThanOrEqualTo(size.height - insets.bottom));

      final Rect loginRect = tester.getRect(find.text(AppStrings.login));
      expect(loginRect.bottom, lessThanOrEqualTo(size.height - insets.bottom));
    }
  });

  testWidgets('welcome screen fits large accessibility text', (
    WidgetTester tester,
  ) async {
    addTearDown(() => _resetViewport(tester));
    _setViewport(tester, const Size(320, 568));

    await tester.pumpWidget(_wrapScaled(const WelcomeScreen(), 2.0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('auth screens fit key phone sizes', (WidgetTester tester) async {
    addTearDown(() => _resetViewport(tester));

    for (final Size size in _authSizes) {
      _setViewport(tester, size);

      await tester.pumpWidget(_wrap(const SignupScreen()));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Sign up overflowed at ${size.width}x${size.height}.',
      );

      await tester.pumpWidget(_wrap(const LoginScreen()));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Login overflowed at ${size.width}x${size.height}.',
      );

      await tester.pumpWidget(
        _wrap(
          const OtpScreen(
            args: OtpArgs(
              mobileNumber: '3001234567',
              purpose: OtpPurpose.signup,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        tester.takeException(),
        isNull,
        reason: 'OTP overflowed at ${size.width}x${size.height}.',
      );

      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
