import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';

/// A hand-drawn vegetable market stall used on the welcome screen.
///
/// Everything is painted with [CustomPainter] so the app ships without any
/// image assets while still looking bespoke and premium.
class VegetableMarketIllustration extends StatelessWidget {
  const VegetableMarketIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _VegetableMarketPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _VegetableMarketPainter extends CustomPainter {
  const _VegetableMarketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    _drawGround(canvas, w, h);
    _drawSun(canvas, w, h);
    _drawStallInterior(canvas, w, h);
    _drawAwning(canvas, w, h);
    _drawSignBoard(canvas, w, h);
    _drawPosts(canvas, w, h);
    _drawCounter(canvas, w, h);
    _drawCrates(canvas, w, h);
    _drawFloatingLeaves(canvas, w, h);
  }

  void _drawGround(Canvas canvas, double w, double h) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.865),
        width: w * 0.76,
        height: h * 0.06,
      ),
      Paint()..color = AppColors.primaryDeep.withValues(alpha: 0.10),
    );
  }

  void _drawSun(Canvas canvas, double w, double h) {
    final Offset center = Offset(w * 0.84, h * 0.16);
    canvas.drawCircle(
      center,
      w * 0.085,
      Paint()..color = AppColors.amber.withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      center,
      w * 0.052,
      Paint()..color = AppColors.amber.withValues(alpha: 0.75),
    );
  }

  void _drawStallInterior(Canvas canvas, double w, double h) {
    final RRect interior = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.12, h * 0.25, w * 0.88, h * 0.66),
      Radius.circular(w * 0.03),
    );
    canvas.drawRRect(interior, Paint()..color = AppColors.lightGreen);
    canvas.drawRRect(
      interior,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.border,
    );
  }

  void _drawAwning(Canvas canvas, double w, double h) {
    final double left = w * 0.075;
    final double right = w * 0.925;
    final double top = h * 0.095;
    final double bottom = h * 0.265;
    final double stripeWidth = (right - left) / 10;
    final double scallopRadius = stripeWidth * 0.54;

    // Scalloped bottom edge. Draw full circles first, then let the stripe
    // block cover their top halves.
    for (int i = 0; i < 10; i++) {
      final Offset center = Offset(left + stripeWidth * (i + 0.5), bottom);
      canvas.drawCircle(
        center,
        scallopRadius,
        Paint()..color = i.isEven ? AppColors.primary : AppColors.white,
      );
    }

    final RRect body = RRect.fromRectAndRadius(
      Rect.fromLTRB(left, top, right, bottom),
      Radius.circular(w * 0.02),
    );

    canvas.save();
    canvas.clipRRect(body);
    for (int i = 0; i < 10; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          left + stripeWidth * i,
          top,
          stripeWidth + 0.6,
          bottom - top,
        ),
        Paint()..color = i.isEven ? AppColors.primary : AppColors.white,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(left, bottom - h * 0.022, right - left, h * 0.022),
      Paint()..color = AppColors.primaryDeep.withValues(alpha: 0.10),
    );
    canvas.restore();

    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.primaryDark.withValues(alpha: 0.45),
    );
  }

  void _drawSignBoard(Canvas canvas, double w, double h) {
    final Rect board = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.345),
      width: w * 0.38,
      height: h * 0.085,
    );
    final RRect rr = RRect.fromRectAndRadius(board, Radius.circular(w * 0.018));

    canvas.drawRRect(
      rr.shift(Offset(0, h * 0.008)),
      Paint()
        ..color = AppColors.primaryDeep.withValues(alpha: 0.14)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.012),
    );
    canvas.drawRRect(rr, Paint()..color = AppColors.white);
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.border,
    );

    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: 'SABZIMATE',
        style: TextStyle(
          color: AppColors.primaryDeep,
          fontSize: w * 0.038,
          fontWeight: FontWeight.w800,
          letterSpacing: w * 0.006,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(
        board.center.dx - textPainter.width / 2,
        board.center.dy - textPainter.height / 2,
      ),
    );
  }

  void _drawPosts(Canvas canvas, double w, double h) {
    final Paint postPaint = Paint()..color = AppColors.primaryDark;
    for (final double x in <double>[w * 0.13, w * 0.842]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, h * 0.25, w * 0.028, h * 0.40),
          Radius.circular(w * 0.014),
        ),
        postPaint,
      );
    }
  }

  void _drawCounter(Canvas canvas, double w, double h) {
    final RRect body = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.08, h * 0.625, w * 0.92, h * 0.835),
      Radius.circular(w * 0.035),
    );

    canvas.drawRRect(
      body.shift(Offset(0, h * 0.012)),
      Paint()
        ..color = AppColors.primaryDeep.withValues(alpha: 0.14)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.018),
    );
    canvas.drawRRect(body, Paint()..color = AppColors.white);
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.border,
    );

    final RRect topBand = RRect.fromRectAndCorners(
      Rect.fromLTRB(w * 0.08, h * 0.625, w * 0.92, h * 0.70),
      topLeft: Radius.circular(w * 0.035),
      topRight: Radius.circular(w * 0.035),
    );
    canvas.drawRRect(topBand, Paint()..color = AppColors.lightGreen);
    canvas.drawLine(
      Offset(w * 0.08, h * 0.70),
      Offset(w * 0.92, h * 0.70),
      Paint()
        ..color = AppColors.softBorder
        ..strokeWidth = 1.2,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.78),
          width: w * 0.11,
          height: h * 0.018,
        ),
        Radius.circular(h * 0.009),
      ),
      Paint()..color = AppColors.softBorder,
    );
  }

  void _drawCrates(Canvas canvas, double w, double h) {
    // Left crate — tomatoes.
    _drawTomato(canvas, Offset(w * 0.195, h * 0.515), w * 0.031);
    _drawTomato(canvas, Offset(w * 0.255, h * 0.505), w * 0.033);
    _drawTomato(canvas, Offset(w * 0.315, h * 0.515), w * 0.031);
    _drawCrate(
      canvas,
      Rect.fromLTRB(w * 0.15, h * 0.535, w * 0.355, h * 0.662),
    );

    // Middle crate — carrots and leafy greens.
    _drawGreens(canvas, Offset(w * 0.55, h * 0.49), w * 0.055, AppColors.leaf);
    _drawCarrot(canvas, Offset(w * 0.415, h * 0.492), w * 0.028);
    _drawCarrot(canvas, Offset(w * 0.465, h * 0.482), w * 0.030);
    _drawCrate(
      canvas,
      Rect.fromLTRB(w * 0.375, h * 0.515, w * 0.58, h * 0.662),
    );

    // Right crate — eggplant and onion.
    _drawGreens(canvas, Offset(w * 0.785, h * 0.50), w * 0.05, AppColors.leaf);
    _drawEggplant(canvas, Offset(w * 0.655, h * 0.487), w * 0.031);
    _drawOnion(canvas, Offset(w * 0.735, h * 0.508), w * 0.026);
    _drawCrate(
      canvas,
      Rect.fromLTRB(w * 0.60, h * 0.535, w * 0.815, h * 0.662),
    );

    // A small price tag on the middle crate.
    _drawPriceTag(
      canvas,
      Rect.fromCenter(
        center: Offset(w * 0.478, h * 0.612),
        width: w * 0.105,
        height: h * 0.045,
      ),
    );
  }

  void _drawCrate(Canvas canvas, Rect rect) {
    final RRect rr = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.width * 0.10),
    );
    canvas.drawRRect(rr, Paint()..color = AppColors.crate);

    final Paint linePaint = Paint()
      ..color = AppColors.crateLine.withValues(alpha: 0.85)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    // Vertical slats.
    for (int i = 1; i <= 3; i++) {
      final double x = rect.left + rect.width * i / 4;
      canvas.drawLine(
        Offset(x, rect.top + 3),
        Offset(x, rect.bottom - 3),
        linePaint,
      );
    }
    // Horizontal rim + base line.
    canvas.drawLine(
      Offset(rect.left + 2, rect.top + rect.height * 0.28),
      Offset(rect.right - 2, rect.top + rect.height * 0.28),
      linePaint,
    );
    canvas.drawLine(
      Offset(rect.left + 2, rect.bottom - rect.height * 0.18),
      Offset(rect.right - 2, rect.bottom - rect.height * 0.18),
      linePaint,
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = AppColors.crateLine,
    );
  }

  void _drawTomato(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(center, radius, Paint()..color = AppColors.tomato);
    canvas.drawCircle(
      center.translate(-radius * 0.28, -radius * 0.30),
      radius * 0.30,
      Paint()..color = AppColors.white.withValues(alpha: 0.45),
    );
    final Path leaf = Path()
      ..moveTo(center.dx - radius * 0.50, center.dy - radius * 0.72)
      ..lineTo(center.dx, center.dy - radius * 1.12)
      ..lineTo(center.dx + radius * 0.50, center.dy - radius * 0.72)
      ..lineTo(center.dx, center.dy - radius * 0.52)
      ..close();
    canvas.drawPath(leaf, Paint()..color = AppColors.leaf);
  }

  void _drawCarrot(Canvas canvas, Offset center, double radius) {
    // Green top.
    _drawLeaf(
      canvas,
      center.translate(-radius * 0.28, -radius * 1.05),
      radius * 1.15,
      -0.55,
      AppColors.leaf,
    );
    _drawLeaf(
      canvas,
      center.translate(radius * 0.18, -radius * 1.15),
      radius * 1.0,
      0.25,
      AppColors.leafLight,
    );

    final Path carrot = Path()
      ..moveTo(center.dx - radius * 0.58, center.dy - radius * 0.62)
      ..quadraticBezierTo(
        center.dx,
        center.dy - radius * 0.92,
        center.dx + radius * 0.58,
        center.dy - radius * 0.62,
      )
      ..lineTo(center.dx + radius * 0.12, center.dy + radius * 0.92)
      ..quadraticBezierTo(
        center.dx,
        center.dy + radius * 1.12,
        center.dx - radius * 0.12,
        center.dy + radius * 0.92,
      )
      ..close();
    canvas.drawPath(carrot, Paint()..color = AppColors.carrot);

    final Paint detail = Paint()
      ..color = AppColors.white.withValues(alpha: 0.45)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center.translate(-radius * 0.20, -radius * 0.10),
      center.translate(radius * 0.02, radius * 0.10),
      detail,
    );
    canvas.drawLine(
      center.translate(-radius * 0.05, radius * 0.28),
      center.translate(radius * 0.12, radius * 0.40),
      detail,
    );
  }

  void _drawEggplant(Canvas canvas, Offset center, double radius) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.32);
    final Rect body = Rect.fromCenter(
      center: Offset.zero,
      width: radius * 1.35,
      height: radius * 1.95,
    );
    canvas.drawOval(body, Paint()..color = AppColors.eggplant);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-radius * 0.22, -radius * 0.35),
        width: radius * 0.38,
        height: radius * 0.72,
      ),
      Paint()..color = AppColors.white.withValues(alpha: 0.32),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(0, -radius * 1.0),
        width: radius * 0.95,
        height: radius * 0.55,
      ),
      3.14,
      3.14,
      false,
      Paint()
        ..color = AppColors.leaf
        ..style = PaintingStyle.fill,
    );
    canvas.drawLine(
      Offset(0, -radius * 1.2),
      Offset(0, -radius * 1.6),
      Paint()
        ..color = AppColors.leaf
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  void _drawOnion(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(center, radius, Paint()..color = AppColors.amber);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      3.5,
      1.7,
      false,
      Paint()
        ..color = AppColors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.6),
      3.5,
      1.7,
      false,
      Paint()
        ..color = AppColors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    final Path sprout = Path()
      ..moveTo(center.dx, center.dy - radius * 0.85)
      ..quadraticBezierTo(
        center.dx + radius * 0.35,
        center.dy - radius * 1.5,
        center.dx + radius * 0.12,
        center.dy - radius * 1.75,
      );
    canvas.drawPath(
      sprout,
      Paint()
        ..color = AppColors.leaf
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawGreens(Canvas canvas, Offset center, double size, Color color) {
    final Paint paint = Paint()..color = color;
    canvas.drawCircle(
      center.translate(-size * 0.55, size * 0.10),
      size * 0.62,
      paint,
    );
    canvas.drawCircle(
      center.translate(size * 0.15, -size * 0.30),
      size * 0.72,
      Paint()..color = AppColors.leafLight,
    );
    canvas.drawCircle(
      center.translate(size * 0.70, size * 0.18),
      size * 0.58,
      paint,
    );
    canvas.drawCircle(
      center.translate(0, size * 0.35),
      size * 0.55,
      Paint()..color = color.withValues(alpha: 0.85),
    );
  }

  void _drawPriceTag(Canvas canvas, Rect rect) {
    final RRect rr = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.height * 0.35),
    );
    canvas.drawRRect(rr, Paint()..color = AppColors.white);
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.border,
    );
    final Paint textLine = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(
        rect.left + rect.width * 0.22,
        rect.center.dy - rect.height * 0.16,
      ),
      Offset(
        rect.right - rect.width * 0.22,
        rect.center.dy - rect.height * 0.16,
      ),
      textLine,
    );
    canvas.drawLine(
      Offset(
        rect.left + rect.width * 0.30,
        rect.center.dy + rect.height * 0.16,
      ),
      Offset(
        rect.right - rect.width * 0.30,
        rect.center.dy + rect.height * 0.16,
      ),
      Paint()
        ..color = AppColors.mutedText
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawFloatingLeaves(Canvas canvas, double w, double h) {
    _drawLeaf(
      canvas,
      Offset(w * 0.055, h * 0.32),
      w * 0.058,
      -0.45,
      AppColors.leaf.withValues(alpha: 0.75),
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.95, h * 0.40),
      w * 0.05,
      0.7,
      AppColors.primary.withValues(alpha: 0.65),
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.045, h * 0.62),
      w * 0.042,
      -1.0,
      AppColors.leafLight,
    );
  }

  void _drawLeaf(
    Canvas canvas,
    Offset center,
    double length,
    double angle,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final Path path = Path()
      ..moveTo(0, -length / 2)
      ..quadraticBezierTo(length * 0.55, -length * 0.05, 0, length / 2)
      ..quadraticBezierTo(-length * 0.55, -length * 0.05, 0, -length / 2);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawLine(
      Offset(0, -length * 0.32),
      Offset(0, length * 0.32),
      Paint()
        ..color = AppColors.white.withValues(alpha: 0.45)
        ..strokeWidth = 1,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VegetableMarketPainter oldDelegate) => false;
}
