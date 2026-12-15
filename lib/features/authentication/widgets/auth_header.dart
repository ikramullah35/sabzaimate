import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/lang_controller.dart';
import '../../../shared/widgets/sabzimate_logo.dart';

/// Centered logo + title + subtitle used by the auth screens.
class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.logoMarkSize = 46,
  });

  final String title;
  final String subtitle;
  final double logoMarkSize;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double effectiveMarkSize = screenWidth < 360 ? 40 : logoMarkSize;
    return Column(
      children: [
        SabziMateLogo(
          markSize: effectiveMarkSize,
          wordmarkSize: effectiveMarkSize * 0.58,
        ),
        SizedBox(height: screenWidth < 360 ? 18 : 24),
        TrText(
          title,
          textAlign: TextAlign.center,
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        TrText(
          subtitle,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.mutedText,
            fontSize: 14.5,
          ),
        ),
      ],
    );
  }
}
