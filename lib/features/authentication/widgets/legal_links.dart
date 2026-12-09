import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';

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
        const Text(AppStrings.termsPrefix, style: bodyStyle),
        _LegalLink(
          label: AppStrings.termsOfService,
          onTap: () => _showLegalSheet(
            context,
            AppStrings.termsOfService,
          ),
        ),
        const Text(AppStrings.and, style: bodyStyle),
        _LegalLink(
          label: AppStrings.privacyPolicy,
          onTap: () => _showLegalSheet(
            context,
            AppStrings.privacyPolicy,
          ),
        ),
        const Text(AppStrings.termsSuffix, style: bodyStyle),
      ],
    );
  }

  void _showLegalSheet(BuildContext context, String title) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: Theme.of(sheetContext).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  AppStrings.legalNotice,
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 14,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text(AppStrings.close),
                ),
              ],
            ),
          ),
        );
      },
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
        child: Text(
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
