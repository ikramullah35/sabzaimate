import 'package:material_ui/material_ui.dart';

import '../../core/services/lang_controller.dart';

/// Language names are always shown in their own script.
const Map<String, String> languageNames = {'en': 'English', 'ur': 'اردو', 'both': 'English + اردو'};

/// Compact language menu for screens shown before sign-in.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = LangScope.modeOf(context);
    return PopupMenuButton<String>(
      tooltip: tr(context, 'Language'),
      initialValue: mode,
      onSelected: (code) => LangScope.of(context).setLang(code),
      itemBuilder: (_) => [
        for (final e in languageNames.entries) PopupMenuItem(value: e.key, child: Text(e.value)),
      ],
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.language_rounded, size: 20),
          const SizedBox(width: 6),
          Text(languageNames[mode]!),
        ]),
      ),
    );
  }
}
