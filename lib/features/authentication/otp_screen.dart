import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/services/demo_auth_service.dart';
import '../../core/utils/validators.dart';
import '../../shared/widgets/demo_banner.dart';
import '../../shared/widgets/fade_slide_in.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/otp_input.dart';
import 'widgets/primary_button.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.args});

  final OtpArgs args;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen>
    with SingleTickerProviderStateMixin {
  static const int _resendSeconds = 60;

  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocus = FocusNode();

  late final AnimationController _shakeController;
  late final Animation<double> _shake;
  Timer? _timer;

  int _secondsRemaining = _resendSeconds;
  bool _verifying = false;
  bool _resending = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );
    _shake = TweenSequence<double>([
      TweenSequenceItem<double>(tween: Tween<double>(begin: 0, end: -9), weight: 1),
      TweenSequenceItem<double>(tween: Tween<double>(begin: -9, end: 9), weight: 2),
      TweenSequenceItem<double>(tween: Tween<double>(begin: 9, end: -6), weight: 2),
      TweenSequenceItem<double>(tween: Tween<double>(begin: -6, end: 4), weight: 2),
      TweenSequenceItem<double>(tween: Tween<double>(begin: 4, end: 0), weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeController, curve: Curves.easeOut));
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _shakeController.dispose();
    _otpController.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  void _triggerShake() {
    _shakeController.forward(from: 0);
  }

  Future<void> _verify() async {
    if (_verifying || _resending) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();

    final String code = _otpController.text;
    final String? validation = Validators.otp(code);
    if (validation != null) {
      setState(() => _errorText = validation);
      _triggerShake();
      _otpFocus.requestFocus();
      return;
    }

    setState(() {
      _verifying = true;
      _errorText = null;
    });

    bool verified = false;
    try {
      verified = await const DemoAuthService().verifyOtp(
        mobileNumber: widget.args.mobileNumber,
        otp: code,
      );
    } finally {
      if (mounted) {
        setState(() => _verifying = false);
      }
    }

    if (!mounted) {
      return;
    }

    if (verified) {
      _timer?.cancel();
      await _showSuccessDialog();
      if (!mounted) {
        return;
      }
      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    } else {
      setState(() {
        _errorText = 'Incorrect OTP. Use the demo code ${DemoAuthService.demoOtp}.';
      });
      _triggerShake();
      _otpFocus.requestFocus();
    }
  }

  Future<void> _resend() async {
    if (_secondsRemaining > 0 || _resending || _verifying) {
      return;
    }
    setState(() {
      _resending = true;
      _errorText = null;
      _secondsRemaining = _resendSeconds;
    });
    _otpController.clear();
    try {
      await const DemoAuthService().requestOtp(widget.args.mobileNumber);
    } finally {
      if (mounted) {
        setState(() => _resending = false);
      }
    }
    if (!mounted) {
      return;
    }
    _startCountdown();
    _otpFocus.requestFocus();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'OTP resent. Demo code: ${DemoAuthService.demoOtp}.',
          ),
        ),
      );
  }

  Future<void> _showSuccessDialog() {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return _SuccessDialog(
          onDone: () => Navigator.of(dialogContext).pop(),
        );
      },
    );
  }

  String get _countdownLabel {
    final String minutes = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final String seconds = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String mobile = Validators.formatMobile(widget.args.mobileNumber);

    return AuthScaffold(
      child: AutofillGroup(
        child: FadeSlideIn(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthHeader(
                title: AppStrings.otpTitle,
                subtitle: AppStrings.otpSubtitle,
              ),
              const SizedBox(height: 18),
              Center(child: _PurposePill(label: widget.args.purposeLabel)),
              const SizedBox(height: 14),
              Text.rich(
                TextSpan(
                  text: '${AppStrings.otpSentTo} ',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedText,
                  ),
                  children: [
                    TextSpan(
                      text: mobile,
                      style: const TextStyle(
                        color: AppColors.darkText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              const DemoBanner(message: AppStrings.demoOtpBanner),
              const SizedBox(height: 26),
              AnimatedBuilder(
                animation: _shakeController,
                builder: (BuildContext context, Widget? child) {
                  return Transform.translate(
                    offset: Offset(_shake.value, 0),
                    child: child,
                  );
                },
                child: OtpInput(
                  controller: _otpController,
                  focusNode: _otpFocus,
                  hasError: _errorText != null,
                  enabled: !_verifying && !_resending,
                  onChanged: (_) {
                    if (_errorText != null) {
                      setState(() => _errorText = null);
                    }
                  },
                  onCompleted: (_) {
                    if (!_verifying && !_resending) {
                      _verify();
                    }
                  },
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: AppColors.error,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _errorText!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: AppStrings.verify,
                isLoading: _verifying,
                enabled: !_verifying && !_resending,
                onPressed: _verify,
              ),
              const SizedBox(height: 18),
              Center(child: _buildResendRow()),
              const SizedBox(height: 4),
              Center(
                child: TextButton(
                  onPressed: _verifying
                      ? null
                      : () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          Navigator.of(context).pop();
                        },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.mutedText,
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text(AppStrings.changeNumber),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'By verifying you agree to SabziMate’s Terms of Service.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.faintText,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResendRow() {
    if (_resending) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2.2),
      );
    }
    if (_secondsRemaining > 0) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_clock_rounded,
              size: 16,
              color: AppColors.mutedText,
            ),
            const SizedBox(width: 6),
            Text(
              '${AppStrings.resendOtp} in $_countdownLabel',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedText,
              ),
            ),
          ],
        ),
      );
    }
    return TextButton.icon(
      onPressed: _resend,
      icon: const Icon(Icons.refresh_rounded, size: 18),
      label: const Text(AppStrings.resendOtp),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
    );
  }
}

class _PurposePill extends StatelessWidget {
  const _PurposePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_user_rounded,
            size: 14,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessDialog extends StatelessWidget {
  const _SuccessDialog({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 520),
              curve: Curves.elasticOut,
              builder: (BuildContext context, double value, Widget? child) {
                return Transform.scale(scale: value, child: child);
              },
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryShadow(0.35),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppColors.white,
                  size: 40,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              AppStrings.verifiedTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            Text(
              AppStrings.verifiedMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: AppStrings.backToWelcome,
              onPressed: onDone,
            ),
          ],
        ),
      ),
    );
  }
}
