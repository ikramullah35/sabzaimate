import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/lang_controller.dart';

/// "Already have an account? Login" / "Don't have an account? Sign Up" prompt.
class AccountPrompt extends StatelessWidget {
  const AccountPrompt({
    super.key,
    required this.question,
    required this.actionLabel,
    required this.onPressed,
    this.compact = false,
  });

  final String question;
  final String actionLabel;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TrText(
          question,
          style: TextStyle(
            fontSize: compact ? 13 : 14,
            fontWeight: FontWeight.w500,
            color: AppColors.mutedText,
          ),
        ),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 6 : 8,
              vertical: compact ? 2 : 4,
            ),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
          child: TrText(
            actionLabel,
            style: TextStyle(
              fontSize: compact ? 13.5 : 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
