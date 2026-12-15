import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';

/// Lets the user choose a picture; null when they cancel.
Future<String?> pickPhoto() async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 512);
  return file == null ? null : base64Encode(await file.readAsBytes());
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
    Uint8List? bytes;
    if (data != null && data!.isNotEmpty) {
      try {
        bytes = base64Decode(data!);
      } on FormatException {
        bytes = null;
      }
    }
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
