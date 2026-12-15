import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/lang_controller.dart';
import '../../shared/widgets/photo_box.dart';

/// Scrolling page with a readable maximum width on tablets and desktop.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: TrText(title)),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
            ),
          ),
        ),
      );
}

class SettingsHeading extends StatelessWidget {
  const SettingsHeading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 20, 4, 8),
        child: TrText(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF7A8780))),
      );
}

class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: scheme.outlineVariant)),
      child: Column(children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
          children[i],
        ],
      ]),
    );
  }
}

/// Picture with change and remove actions.
class PhotoEditor extends StatelessWidget {
  const PhotoEditor({super.key, required this.data, required this.icon, required this.onChanged, this.circle = false});
  final String? data;
  final IconData icon;
  final ValueChanged<String> onChanged;
  final bool circle;

  Future<void> _pick(BuildContext context) async {
    try {
      final picked = await pickPhoto();
      if (picked != null) onChanged(picked);
    } catch (_) {
      if (context.mounted) showNote(context, 'Could not open that picture.');
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(circle ? 48 : 28),
          child: PhotoBox(data: data, size: 96, icon: icon, circle: circle),
        ),
        Wrap(alignment: WrapAlignment.center, children: [
          TextButton.icon(onPressed: () => _pick(context), icon: const Icon(Icons.photo_camera_outlined, size: 18), label: const TrText('Change picture')),
          if (data != null && data!.isNotEmpty)
            TextButton(onPressed: () => onChanged(''), child: const TrText('Remove', style: TextStyle(color: AppColors.error))),
        ]),
      ]);
}

void showNote(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(tr(context, message))));
