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
import 'widgets/legal_links.dart';
import 'widgets/or_divider.dart';
import 'widgets/primary_button.dart';
import 'widgets/social_login_button.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.authService});

  final FirebaseEmailAuthService? authService;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  late final FirebaseEmailAuthService _authService;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? FirebaseEmailAuthService();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _showError(String message) {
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
      await _authService.signUp(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      Object? emailError;
      try {
        await _authService.resendEmailVerification();
      } catch (e) {
        emailError = e;
      }
      if (!mounted) return;
      if (emailError != null) {
        _showError(
          '${tr(context, 'Account created, but the verification email was not sent.')} '
          '${tr(context, FirebaseEmailAuthService.messageForError(emailError))}',
        );
      }
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.verifyEmail,
        (route) => false,
        arguments: _emailController.text.trim(),
      );
    } catch (e) {
      if (!mounted) return;
      _showError(FirebaseEmailAuthService.messageForError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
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
      _showError(FirebaseEmailAuthService.messageForError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openLogin() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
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
                  title: AppStrings.signupTitle,
                  subtitle: AppStrings.signupSubtitle,
                ),
                const SizedBox(height: 28),
                CustomTextField(
                  controller: _nameController,
                  fieldKey: const Key('signupNameField'),
                  label: AppStrings.fullNameLabel,
                  hint: AppStrings.fullNameHint,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const <String>[AutofillHints.name],
                  validator: Validators.name,
                  enabled: !_loading,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _emailController,
                  fieldKey: const Key('signupEmailField'),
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
                  fieldKey: const Key('signupPasswordField'),
                  label: 'Password',
                  hint: 'At least 6 characters',
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  validator: Validators.password,
                  enabled: !_loading,
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _confirmController,
                  fieldKey: const Key('signupConfirmField'),
                  label: 'Confirm Password',
                  hint: 'Re-enter your password',
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  validator: (v) => Validators.confirmPassword(v, _passwordController.text),
                  enabled: !_loading,
                  onFieldSubmitted: (_) => _submit(),
                  suffixIcon: IconButton(
                    icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
                const SizedBox(height: 22),
                PrimaryButton(
                  label: 'Create Account',
                  isLoading: _loading,
                  enabled: !_loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 20),
                const OrDivider(),
                const SizedBox(height: 20),
                SocialLoginButton(
                  label: AppStrings.continueWithGoogle,
                  enabled: !_loading,
                  onPressed: _googleSignIn,
                ),
                const SizedBox(height: 20),
                const LegalLinks(),
                const SizedBox(height: 10),
                AccountPrompt(
                  question: AppStrings.haveAccount,
                  actionLabel: AppStrings.login,
                  onPressed: _openLogin,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

