import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/services/firebase_email_auth_service.dart';
import '../../core/services/lang_controller.dart';
import '../../core/utils/validators.dart';
import '../../shared/widgets/fade_slide_in.dart';
import 'widgets/account_prompt.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/custom_text_field.dart';
import 'widgets/or_divider.dart';
import 'widgets/primary_button.dart';
import 'widgets/social_login_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.authService});

  final FirebaseEmailAuthService? authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  late final FirebaseEmailAuthService _authService;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _resetting = false;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? FirebaseEmailAuthService();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(tr(context, message))));
  }

  Future<void> _submit() async {
    if (_loading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _loading = true);
    try {
      await _authService.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      _showMessage(FirebaseEmailAuthService.messageForError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    if (_resetting) return;
    final String email = _emailController.text.trim();
    final String? emailError = Validators.email(email);
    if (emailError != null) {
      _showMessage('Enter your email address first, then tap Forgot Password.');
      return;
    }
    setState(() => _resetting = true);
    try {
      await _authService.sendPasswordReset(email);
      if (!mounted) return;
      _showMessage(tr(context, 'If an account exists for {email}, a reset link has been sent. Check your spam folder too.', args: {'email': ltr(email)}));
    } catch (e) {
      if (!mounted) return;
      _showMessage(FirebaseEmailAuthService.messageForError(e));
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  Future<void> _googleSignIn() async {
    if (_loading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _loading = true);
    try {
      final credential = await _authService.signInWithGoogle();
      if (credential == null || !mounted) return;
      // The AuthGate below opens the dashboard.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      _showMessage(FirebaseEmailAuthService.messageForError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openSignup() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.signup);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: FadeSlideIn(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthHeader(
                  title: AppStrings.loginTitle,
                  subtitle: AppStrings.loginSubtitle,
                ),
                const SizedBox(height: 30),
                CustomTextField(
                  controller: _emailController,
                  fieldKey: const Key('loginEmailField'),
                  label: 'Email Address',
                  hint: 'ali@example.com',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.email],
                  validator: Validators.email,
                  enabled: !_loading,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _passwordController,
                  fieldKey: const Key('loginPasswordField'),
                  label: 'Password',
                  hint: 'Enter your password',
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.password],
                  validator: Validators.password,
                  enabled: !_loading,
                  onFieldSubmitted: (_) => _submit(),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: _loading || _resetting ? null : _forgotPassword,
                    child: _resetting
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const TrText('Forgot Password?'),
                  ),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  label: 'Login',
                  isLoading: _loading,
                  enabled: !_loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 20),
                const OrDivider(),
                const SizedBox(height: 20),
                SocialLoginButton(
                  label: AppStrings.continueWithGoogleLogin,
                  enabled: !_loading,
                  onPressed: _googleSignIn,
                ),
                const SizedBox(height: 18),
                AccountPrompt(
                  question: AppStrings.noAccount,
                  actionLabel: AppStrings.signUp,
                  onPressed: _openSignup,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


