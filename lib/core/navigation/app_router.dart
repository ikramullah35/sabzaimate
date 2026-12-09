import 'package:material_ui/material_ui.dart';

import '../../features/authentication/login_screen.dart';
import '../../features/authentication/otp_screen.dart';
import '../../features/authentication/signup_screen.dart';
import '../../features/onboarding/welcome_screen.dart';
import 'app_routes.dart';

/// Small, organised navigation layer.
///
/// We use the built-in [Navigator] with [onGenerateRoute] instead of a heavy
/// routing package so the first milestone has zero extra dependencies. Every
/// route shares the same subtle fade + slide transition.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.signup:
        return _fadeSlideRoute(const SignupScreen(), settings);
      case AppRoutes.login:
        return _fadeSlideRoute(const LoginScreen(), settings);
      case AppRoutes.otp:
        final Object? args = settings.arguments;
        if (args is OtpArgs) {
          return _fadeSlideRoute(OtpScreen(args: args), settings);
        }
        // Fall back to Welcome if the OTP screen is opened without args.
        return _fadeSlideRoute(const WelcomeScreen(), settings);
      case AppRoutes.welcome:
      default:
        return _fadeSlideRoute(const WelcomeScreen(), settings);
    }
  }

  static PageRouteBuilder<dynamic> _fadeSlideRoute(
    Widget page,
    RouteSettings settings,
  ) {
    return PageRouteBuilder<dynamic>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final Animation<double> curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}
