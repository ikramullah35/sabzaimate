import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/services/lang_controller.dart';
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
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.maxWidth;
          final double hPad = width < 380 ? 18.0 : 24.0;
          final double minHeight = math.max(0, constraints.maxHeight - 24);
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: minHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _animated(0, const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: SabziMateLogo(markSize: 42, wordmarkSize: 24))),
                        LanguageButton(),
                      ])),
                      const SizedBox(height: 14),
                      _animated(1, Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [scheme.surface, AppColors.lightGreen.withValues(alpha: 0.75)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: const ClipRRect(borderRadius: BorderRadius.all(Radius.circular(20)), child: SizedBox(height: 210, child: VegetableMarketIllustration())),
                      )),
                      const SizedBox(height: 18),
                      _animated(2, Text(tr(context, AppStrings.tagline).toUpperCase(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primary))),
                      const SizedBox(height: 8),
                      _animated(3, TrText(AppStrings.welcomeHeading, textAlign: TextAlign.center, style: textTheme.displaySmall?.copyWith(fontSize: 30))),
                      const SizedBox(height: 10),
                      _animated(4, TrText(AppStrings.welcomeSubtitle, textAlign: TextAlign.center, style: textTheme.bodyMedium?.copyWith(fontSize: 14.5, height: 1.55))),
                      const SizedBox(height: 18),
                      _animated(5, _BenefitsCard()),
                      const SizedBox(height: 20),
                      _animated(6, FilledButton.icon(
                        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.signup),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const TrText(AppStrings.getStarted),
                      )),
                      const SizedBox(height: 6),
                      _animated(7, AccountPrompt(question: AppStrings.alreadyHaveAccount, actionLabel: AppStrings.login, onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login))),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _BenefitsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: scheme.outlineVariant)),
      child: const Column(children: [
        _BenefitTile(icon: Icons.receipt_long_rounded, title: AppStrings.benefitSales, subtitle: AppStrings.benefitSalesDetail),
        Divider(height: 1),
        _BenefitTile(icon: Icons.account_balance_wallet_rounded, title: AppStrings.benefitUdhaar, subtitle: AppStrings.benefitUdhaarDetail),
        Divider(height: 1),
        _BenefitTile(icon: Icons.bar_chart_rounded, title: AppStrings.benefitStock, subtitle: AppStrings.benefitStockDetail),
      ]),
    );
  }
}

class _BenefitTile extends StatelessWidget {
  const _BenefitTile({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Container(width: 38, height: 38, decoration: BoxDecoration(color: AppColors.lightGreen, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: AppColors.primary, size: 20)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TrText(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 2),
          TrText(subtitle, style: Theme.of(context).textTheme.bodySmall),
        ])),
      ]),
    );
  }
}


