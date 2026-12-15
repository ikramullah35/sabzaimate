import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/lang_controller.dart';

/// Google sign-in button. UI only until real authentication is configured.
class SocialLoginButton extends StatelessWidget {
  const SocialLoginButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.white,
          side: const BorderSide(color: AppColors.border, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const GoogleGlyph(size: 20),
            const SizedBox(width: 12),
            Flexible(
              child: TrText(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.darkText,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A compact, custom-painted Google "G".
class GoogleGlyph extends StatelessWidget {
  const GoogleGlyph({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: const _GoogleGlyphPainter()),
    );
  }
}

class _GoogleGlyphPainter extends CustomPainter {
  const _GoogleGlyphPainter();

  static const Color _blue = Color(0xFF4285F4);
  static const Color _red = Color(0xFFEA4335);
  static const Color _yellow = Color(0xFFFBBC05);
  static const Color _green = Color(0xFF34A853);

  @override
  void paint(Canvas canvas, Size size) {
    final double stroke = size.width * 0.22;
    final Rect rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red — top arc.
    canvas.drawArc(
      rect,
      math.pi * 1.06,
      math.pi * 0.52,
      false,
      paint..color = _red,
    );
    // Yellow — left arc.
    canvas.drawArc(
      rect,
      math.pi * 0.60,
      math.pi * 0.46,
      false,
      paint..color = _yellow,
    );
    // Green — bottom arc.
    canvas.drawArc(
      rect,
      math.pi * 0.24,
      math.pi * 0.46,
      false,
      paint..color = _green,
    );
    // Blue — right arc.
    canvas.drawArc(
      rect,
      -math.pi * 0.28,
      math.pi * 0.52,
      false,
      paint..color = _blue,
    );
    // Blue horizontal bar into the centre.
    final double barTop = rect.center.dy - stroke / 2;
    canvas.drawRect(
      Rect.fromLTWH(
        rect.center.dx - stroke * 0.15,
        barTop,
        rect.right - rect.center.dx + stroke * 0.55,
        stroke,
      ),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(covariant _GoogleGlyphPainter oldDelegate) => false;
}
