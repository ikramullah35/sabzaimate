import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/services/lang_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/language_button.dart';
import '../../shared/widgets/sabzimate_logo.dart';
import '../../shared/widgets/vegetable_market_illustration.dart';
import '../authentication/widgets/account_prompt.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _animated(int index, Widget child) {
    final double start = (index * 0.08).clamp(0.0, 0.7);
    final double end = (start + 0.5).clamp(0.0, 1.0);
    final Animation<double> animation = CurvedAnimation(parent: _controller, curve: Interval(start, end, curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(animation), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The hero behind the status bar is light in both themes.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: LayoutBuilder(builder: (BuildContext context, BoxConstraints constraints) {
          // Short screens leave the subtitle out so the rest stays readable.
          final bool short = constraints.maxHeight < 700;
          // One page without scrolling: the picture takes whatever height is
          // left, and the text shrinks only if the screen is very small.
          if (constraints.maxWidth > constraints.maxHeight) {
            return Row(children: [
              Expanded(child: _hero(wide: true)),
              Expanded(
                child: SafeArea(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const SizedBox(height: 12),
                    Flexible(child: _message(context, short: short)),
                    _actions(),
                  ]),
                ),
              ),
            ]);
          }
          return Column(children: [
            Expanded(child: _hero()),
            const SizedBox(height: 18),
            ConstrainedBox(constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.45), child: _message(context, short: short)),
            SafeArea(top: false, child: _actions()),
          ]);
        })),
      ),
    );
  }

  Widget _hero({bool wide = false}) {
    return Theme(
      data: AppTheme.light,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFBFEBCD), AppColors.lightGreen, Color(0xFFFFF3D6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: wide
              ? const BorderRadiusDirectional.horizontal(end: Radius.circular(36))
              : const BorderRadius.vertical(bottom: Radius.circular(36)),
        ),
        child: Stack(children: [
          const PositionedDirectional(top: -70, end: -50, child: _Bubble(size: 220)),
          const PositionedDirectional(bottom: -60, start: -60, child: _Bubble(size: 190)),
          SafeArea(
            bottom: wide,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: Column(children: [
                _animated(0, const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: SabziMateLogo(markSize: 40, wordmarkSize: 24))),
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: LanguageButton())),
                ])),
                Expanded(
                  child: _animated(1, const Center(
                    child: AspectRatio(aspectRatio: 1.35, child: VegetableMarketIllustration()),
                  )),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _message(BuildContext context, {required bool short}) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) => FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: constraints.maxWidth.clamp(0, 460),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _animated(2, Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                child: Text(tr(context, AppStrings.tagline).toUpperCase(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primary)),
              )),
              const SizedBox(height: 12),
              _animated(3, TrText(AppStrings.welcomeHeading, textAlign: TextAlign.center, style: textTheme.displaySmall?.copyWith(fontSize: short ? 23 : 28))),
              if (!short) ...[
                const SizedBox(height: 8),
                _animated(4, TrText(AppStrings.welcomeSubtitle, textAlign: TextAlign.center, style: textTheme.bodyMedium?.copyWith(fontSize: 14, height: 1.5))),
              ],
              const SizedBox(height: 16),
              _animated(5, const IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _BenefitTile(icon: Icons.receipt_long_rounded, color: AppColors.primary, title: AppStrings.benefitSales),
                  SizedBox(width: 10),
                  _BenefitTile(icon: Icons.account_balance_wallet_rounded, color: AppColors.carrot, title: AppStrings.benefitUdhaar),
                  SizedBox(width: 10),
                  _BenefitTile(icon: Icons.bar_chart_rounded, color: AppColors.eggplant, title: AppStrings.benefitStock),
                ]),
              )),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _actions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _animated(6, FilledButton.icon(
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.signup),
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const TrText(AppStrings.getStarted),
          )),
          const SizedBox(height: 2),
          _animated(7, AccountPrompt(question: AppStrings.alreadyHaveAccount, actionLabel: AppStrings.login, onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login))),
        ]),
      ),
    );
  }
}

/// Soft circle behind the hero picture.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.white.withValues(alpha: 0.4)),
      );
}

class _BenefitTile extends StatelessWidget {
  const _BenefitTile({required this.icon, required this.color, required this.title});
  final IconData icon;
  final Color color;
  final String title;
  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: scheme.outlineVariant)),
        child: Column(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 20)),
          const SizedBox(height: 8),
          TrText(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, height: 1.3)),
        ]),
      ),
    );
  }
}
