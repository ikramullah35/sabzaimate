import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/services/demo_auth_service.dart';
import '../../core/utils/validators.dart';
import '../../shared/widgets/fade_slide_in.dart';
import 'widgets/account_prompt.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/or_divider.dart';
import 'widgets/phone_text_field.dart';
import 'widgets/primary_button.dart';
import 'widgets/social_login_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _mobileController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _mobileController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _loading = true);
    final String mobile = Validators.normalizeMobile(_mobileController.text);
    try {
      await const DemoAuthService().requestOtp(mobile);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushNamed(
      AppRoutes.otp,
      arguments: OtpArgs(
        mobileNumber: mobile,
        purpose: OtpPurpose.login,
      ),
    );
  }

  void _showGoogleNotice() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(AppStrings.demoGoogleNotice)),
      );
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
                PhoneTextField(
                  controller: _mobileController,
                  fieldKey: const Key('loginMobileField'),
                  enabled: !_loading,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 22),
                PrimaryButton(
                  label: AppStrings.sendOtp,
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
                  onPressed: _showGoogleNotice,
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
