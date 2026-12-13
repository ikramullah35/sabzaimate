import 'package:material_ui/material_ui.dart';

import '../../features/authentication/auth_gate.dart';
import '../../features/authentication/email_verification_screen.dart';
import '../../features/authentication/login_screen.dart';
import '../../features/authentication/signup_screen.dart';
import '../../features/home/home_screen.dart';
import 'app_routes.dart';

abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.signup:
        return _fadeSlideRoute(const SignupScreen(), settings);
      case AppRoutes.login:
        return _fadeSlideRoute(const LoginScreen(), settings);
      case AppRoutes.verifyEmail:
        final String? email = settings.arguments as String?;
        return _fadeSlideRoute(EmailVerificationScreen(email: email), settings);
      case AppRoutes.home:
        return _fadeSlideRoute(const HomeScreen(), settings);
      case AppRoutes.welcome:
      default:
        return _fadeSlideRoute(const AuthGate(), settings);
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
