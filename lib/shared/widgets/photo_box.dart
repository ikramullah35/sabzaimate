import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/lang_controller.dart';
import 'form_dialog.dart';

/// Lets the user choose a picture; null when they cancel.
Future<String?> pickPhoto() async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 512);
  return file == null ? null : base64Encode(await file.readAsBytes());
}

final Map<String, Uint8List> _decoded = {};

/// Decodes a saved picture; null when there is none or it is damaged.
///
/// Recent pictures are kept, because Flutter only reuses an image it already
/// decoded when it is given the very same bytes.
Uint8List? photoBytes(String? data) {
  if (data == null || data.isEmpty) return null;
  final known = _decoded.remove(data);
  try {
    final bytes = known ?? base64Decode(data);
    _decoded[data] = bytes;
    if (_decoded.length > 60) _decoded.remove(_decoded.keys.first);
    return bytes;
  } on FormatException {
    return null;
  }
}

/// Shows a saved base64 picture, or [icon] when there is none.
class PhotoBox extends StatelessWidget {
  const PhotoBox({super.key, required this.data, required this.size, required this.icon, this.circle = false});
  final String? data;
  final double size;
  final IconData icon;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final bytes = photoBytes(data);
    final placeholder = Icon(icon, color: AppColors.primary, size: size * 0.5);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: AppColors.lightGreen, borderRadius: BorderRadius.circular(circle ? size / 2 : size * 0.3)),
      child: bytes == null ? placeholder : Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => placeholder),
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
