import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';

/// The SabziMate brand mark: a leafy vegetable basket inside a green tile.
class SabziMateLogo extends StatelessWidget {
  const SabziMateLogo({
    super.key,
    this.markSize = 44,
    this.showWordmark = true,
    this.wordmarkColor,
    this.wordmarkSize,
  });

  final double markSize;
  final bool showWordmark;
  final Color? wordmarkColor;
  final double? wordmarkSize;

  @override
  Widget build(BuildContext context) {
    final double textSize = wordmarkSize ?? markSize * 0.62;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LogoMark(size: markSize),
        if (showWordmark) ...[
          SizedBox(width: markSize * 0.30),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: RichText(
                text: TextSpan(
                  text: 'Sabzi',
                  style: TextStyle(
                    fontSize: textSize,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: AppColors.primary,
                  ),
                  children: [
                    TextSpan(
                      text: 'Mate',
                      style: TextStyle(
                        color: wordmarkColor ?? AppColors.darkText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _LogoMark extends StatelessWidget {
  const _LogoMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(size * 0.30),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryShadow(0.32),
            blurRadius: size * 0.34,
            offset: Offset(0, size * 0.14),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(
            child: Padding(
              padding: EdgeInsets.only(top: size * 0.06),
              child: Icon(
                Icons.shopping_basket_rounded,
                color: AppColors.white,
                size: size * 0.46,
              ),
            ),
          ),
          Positioned(
            top: size * 0.11,
            right: size * 0.10,
            child: Transform.rotate(
              angle: -0.35,
              child: Container(
                padding: EdgeInsets.all(size * 0.03),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDeep.withValues(alpha: 0.20),
                      blurRadius: size * 0.10,
                      offset: Offset(0, size * 0.02),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.eco_rounded,
                  color: AppColors.primary,
                  size: size * 0.20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
