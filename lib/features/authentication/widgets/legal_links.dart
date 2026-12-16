import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/services/lang_controller.dart';
import '../../settings/legal_screen.dart';

/// "By continuing, you agree to our Terms of Service and Privacy Policy."
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});

  @override
  Widget build(BuildContext context) {
    const TextStyle bodyStyle = TextStyle(
      color: AppColors.mutedText,
      fontSize: 12.5,
      height: 1.5,
      fontWeight: FontWeight.w500,
    );

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const TrText(AppStrings.termsPrefix, style: bodyStyle),
        _LegalLink(
          label: AppStrings.termsOfService,
          onTap: () => LegalScreen.open(context, privacy: false),
        ),
        const TrText(AppStrings.and, style: bodyStyle),
        _LegalLink(
          label: AppStrings.privacyPolicy,
          onTap: () => LegalScreen.open(context, privacy: true),
        ),
        const TrText(AppStrings.termsSuffix, style: bodyStyle),
      ],
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: TrText(
          label,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 12.5,
            height: 1.5,
            fontWeight: FontWeight.w700,
            decoration: TextDecoration.underline,
            decorationColor: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
