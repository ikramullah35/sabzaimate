import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/services/firebase_email_auth_service.dart';
import '../../core/services/lang_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/fade_slide_in.dart';
import '../../shared/widgets/sabzimate_logo.dart';
import 'widgets/primary_button.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key, this.email, this.authService});

  final String? email;
  final FirebaseEmailAuthService? authService;

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  late final FirebaseEmailAuthService _auth;
  bool _checking = false;
  bool _resending = false;
  int _cooldown = 0;
  Timer? _timer;

  /// The link opens in the browser, so check by itself when the user returns.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(onResume: () => _checkVerified(quiet: true));

  String? get _email => widget.email ?? _auth.currentUser?.email;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? FirebaseEmailAuthService();
    _lifecycle;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 45);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldown <= 1) {
        t.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown -= 1);
      }
    });
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(tr(context, message)),
        backgroundColor: error ? AppColors.error : AppColors.primaryDark,
      ));
  }

  Future<void> _resend() async {
    if (_resending || _cooldown > 0) return;
    setState(() => _resending = true);
    try {
      await _auth.resendEmailVerification();
      if (!mounted) return;
      _startCooldown();
      _showMessage('Verification email sent successfully!');
    } catch (e) {
      if (!mounted) return;
      _showMessage(FirebaseEmailAuthService.messageForError(e), error: true);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Future<void> _checkVerified({bool quiet = false}) async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final User? user = await _auth.reloadCurrentUser();
      if (!mounted) return;
      if (user != null && user.emailVerified) {
        _showMessage('Email verified successfully. Welcome to SabziMate!');
        Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
      } else if (user == null) {
        _showMessage('Your session has expired. Please log in again.', error: true);
        await _logout();
      } else if (!quiet) {
        _showMessage('Your email is not verified yet. Please check your inbox.', error: true);
      }
    } catch (e) {
      if (!mounted || quiet) return;
      _showMessage(FirebaseEmailAuthService.messageForError(e), error: true);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _logout() async {
    try {
      await _auth.signOut();
    } catch (e) {
      if (mounted) _showMessage(FirebaseEmailAuthService.messageForError(e), error: true);
      return;
    }
    if (!mounted) return;
    // Return to the AuthGate: it must be the bottom route, because LoginScreen
    // pops back to it after a successful login.
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.welcome, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData light = AppTheme.light;
    final TextTheme text = light.textTheme;
    // Light-only design, like the other sign-in screens.
    return Theme(
      data: light,
      child: Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: FadeSlideIn(
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.softBorder),
                    boxShadow: [
                      BoxShadow(color: AppColors.primaryShadow(0.08), blurRadius: 30, offset: const Offset(0, 12)),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SabziMateLogo(markSize: 44, wordmarkSize: 26),
                      const SizedBox(height: 24),
                      Container(
                        width: 88,
                        height: 88,
                        decoration: const BoxDecoration(color: AppColors.lightGreen, shape: BoxShape.circle),
                        child: const Icon(Icons.mark_email_read_rounded, color: AppColors.primary, size: 44),
                      ),
                      const SizedBox(height: 20),
                      TrText('Verify Your Email', style: text.headlineSmall, textAlign: TextAlign.center),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(color: AppColors.lightGreen, borderRadius: BorderRadius.circular(12)),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.info_rounded, color: AppColors.primary, size: 18),
                            SizedBox(width: 8),
                            Flexible(child: TrText('Email verification required', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700, fontSize: 13))),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(_email == null ? tr(context, 'your email address') : ltr(_email!), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.darkText)),
                      const SizedBox(height: 10),
                      TrText(
                        'Please check your inbox and click the verification link to activate your SabziMate account.',
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(height: 1.6),
                      ),
                      const SizedBox(height: 22),
                      PrimaryButton(
                        label: _checking ? 'Checking...' : "I've Verified My Email",
                        isLoading: _checking,
                        enabled: !_checking && !_resending,
                        onPressed: () => _checkVerified(),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: (_resending || _cooldown > 0 || _checking) ? null : _resend,
                        icon: _resending
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.refresh_rounded),
                        label: Text(_cooldown > 0 ? tr(context, 'Resend in {n}s', args: {'n': _cooldown}) : tr(context, 'Resend Verification Email')),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: _checking ? null : _logout,
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const TrText('Use a different account'),
                      ),
                      const SizedBox(height: 8),
                      TrText(
                        "Didn't get it? Check your spam/junk folder or try resending.",
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(color: AppColors.faintText),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
