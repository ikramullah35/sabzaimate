import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/legal_text.dart';
import '../../core/services/lang_controller.dart';
import 'settings_widgets.dart';

/// Terms of Service or Privacy Policy, in the language of the app.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.privacy});
  final bool privacy;

  static void open(BuildContext context, {required bool privacy}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LegalScreen(privacy: privacy)));

  @override
  Widget build(BuildContext context) {
    final urdu = LangScope.modeOf(context) == 'ur';
    final sections = privacy
        ? (urdu ? LegalText.privacyUr : LegalText.privacyEn)
        : (urdu ? LegalText.termsUr : LegalText.termsEn);
    final text = Theme.of(context).textTheme;
    return SettingsPage(title: privacy ? AppStrings.privacyPolicy : AppStrings.termsOfService, children: [
      Text('${tr(context, 'Last updated')}: ${ltr(LegalText.updated)}', style: text.bodySmall),
      for (final (heading, body) in sections) ...[
        const SizedBox(height: 20),
        Text(heading, style: text.titleMedium),
        const SizedBox(height: 4),
        Text(body, style: text.bodyMedium),
      ],
      const SizedBox(height: 24),
    ]);
  }
}
