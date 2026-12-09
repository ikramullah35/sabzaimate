import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_routes.dart';
import '../../shared/widgets/sabzimate_logo.dart';
import '../../shared/widgets/vegetable_market_illustration.dart';
import '../authentication/widgets/account_prompt.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _animated(int index, Widget child) {
    final double start = (index * 0.075).clamp(0.0, 0.7);
    final double end = (start + 0.5).clamp(0.0, 1.0);
    final Animation<double> animation = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.07),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  void _openSignup() {
    Navigator.of(context).pushNamed(AppRoutes.signup);
  }

  void _openLogin() {
    Navigator.of(context).pushNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth;
            final double height = constraints.maxHeight;
            final bool isCompact = width < 360;
            final bool isShort = height < 660;
            final bool isMedium = height >= 660 && height < 780;
            final bool isMediumWide = isMedium && width >= 390 && height >= 750;
            final bool useMedium = isMedium && !isMediumWide;
            final bool isVeryShort = height < 540;
            final double horizontalPadding = width < 340
                ? 14
                : width < 400
                ? 18
                : width < 480
                ? 20
                : 24;
            final double topPadding = isVeryShort
                ? 4
                : isShort
                ? 4
                : isMedium
                ? 8
                : 12;
            final double bottomPadding = isVeryShort
                ? 6
                : isShort
                ? 6
                : isMedium
                ? 12
                : 24;
            final double headingSize = isVeryShort
                ? 20
                : isCompact
                ? 22
                : isShort
                ? 25
                : useMedium
                ? 27
                : width < 410
                ? 30
                : 32;
            final double bodySize = isVeryShort
                ? 11.5
                : isCompact
                ? 12
                : isShort
                ? 13
                : useMedium
                ? 13.5
                : 14.5;
            final double taglineSize = isVeryShort
                ? 8.5
                : isCompact
                ? 9
                : isShort
                ? 9.5
                : useMedium
                ? 10
                : 10.5;
            final double logoMarkSize = isVeryShort
                ? 28
                : isCompact
                ? 32
                : isShort
                ? 36
                : useMedium
                ? 40
                : 46;
            final double logoWordmarkSize = logoMarkSize * 0.58;
            final double logoIllustrationGap = isVeryShort
                ? 4
                : isShort
                ? 6
                : useMedium
                ? 8
                : 12;
            final double illustrationPadding = isVeryShort
                ? 6
                : isCompact
                ? 7
                : isShort
                ? 8
                : useMedium
                ? 8
                : 10;
            final double illustrationRadius = isVeryShort
                ? 20
                : isCompact
                ? 24
                : useMedium
                ? 26
                : 28;
            final double illustrationInnerRadius = isVeryShort
                ? 14
                : isCompact
                ? 17
                : useMedium
                ? 19
                : 21;
            final double illustrationHeight = isVeryShort
                ? 76
                : isShort
                ? (height * 0.21).clamp(90.0, 140.0)
                : useMedium
                ? (height * 0.20).clamp(130.0, 160.0)
                : (height * 0.22).clamp(150.0, 240.0);
            final double illustrationTextGap = isVeryShort
                ? 6
                : isShort
                ? 6
                : useMedium
                ? 8
                : 14;
            final double taglineHeadingGap = isVeryShort
                ? 2
                : isShort
                ? 2
                : useMedium
                ? 4
                : 8;
            final double headingSubtitleGap = isVeryShort
                ? 2
                : isShort
                ? 2
                : useMedium
                ? 4
                : 8;
            final double subtitleBenefitsGap = isVeryShort
                ? 6
                : isShort
                ? 6
                : useMedium
                ? 10
                : 16;
            final double benefitsButtonGap = isVeryShort
                ? 6
                : isShort
                ? 6
                : useMedium
                ? 10
                : 16;
            final double buttonPromptGap = isVeryShort
                ? 0
                : isShort
                ? 1
                : useMedium
                ? 2
                : 4;
            final double buttonMinHeight = isVeryShort
                ? 42
                : isShort
                ? 44
                : useMedium
                ? 48
                : 54;
            final double buttonVerticalPadding = isVeryShort
                ? 10
                : isShort
                ? 10
                : useMedium
                ? 12
                : 14;
            final double buttonIconSize = isVeryShort ? 16 : 18;
            final double benefitTilePadding = isVeryShort
                ? 4
                : isShort
                ? 4
                : useMedium
                ? 6
                : 8;
            final double benefitIconSize = isVeryShort
                ? 26
                : isCompact
                ? 28
                : isShort
                ? 30
                : useMedium
                ? 32
                : 34;
            final double benefitCardHorizontalPadding = isVeryShort
                ? 9
                : isCompact
                ? 10
                : 12;
            final double benefitCardVerticalPadding = isVeryShort
                ? 2
                : useMedium
                ? 3
                : 4;
            final double benefitIconGap = isVeryShort
                ? 9
                : isCompact
                ? 10
                : useMedium
                ? 11
                : 13;
            final double benefitTitleSize = isVeryShort
                ? 12
                : isCompact
                ? 12.5
                : isShort
                ? 13
                : useMedium
                ? 13.5
                : 14.5;
            final double benefitSubtitleSize = isVeryShort
                ? 10
                : isCompact
                ? 10.5
                : isShort
                ? 11
                : useMedium
                ? 11.5
                : 12.5;
            final double benefitTitleSubtitleGap = isVeryShort ? 1 : 2;
            final bool densePrompt = isVeryShort || isShort || isMedium;
            final double minHeight = math.max(
              0,
              height - topPadding - bottomPadding,
            );

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                topPadding,
                horizontalPadding,
                bottomPadding,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _animated(
                          0,
                          Align(
                            alignment: Alignment.centerLeft,
                            child: SabziMateLogo(
                              markSize: logoMarkSize,
                              wordmarkSize: logoWordmarkSize,
                            ),
                          ),
                        ),
                        SizedBox(height: logoIllustrationGap),
                        _animated(
                          1,
                          _IllustrationCard(
                            height: illustrationHeight,
                            padding: illustrationPadding,
                            radius: illustrationRadius,
                            innerRadius: illustrationInnerRadius,
                          ),
                        ),
                        SizedBox(height: illustrationTextGap),
                        _animated(
                          2,
                          Text(
                            AppStrings.tagline.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: taglineSize,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        SizedBox(height: taglineHeadingGap),
                        _animated(
                          3,
                          Text(
                            AppStrings.welcomeHeading,
                            textAlign: TextAlign.center,
                            style: textTheme.displaySmall?.copyWith(
                              fontSize: headingSize,
                              color: AppColors.darkText,
                            ),
                          ),
                        ),
                        SizedBox(height: headingSubtitleGap),
                        _animated(
                          4,
                          Text(
                            AppStrings.welcomeSubtitle,
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.mutedText,
                              fontSize: bodySize,
                            ),
                          ),
                        ),
                        SizedBox(height: subtitleBenefitsGap),
                        _animated(
                          5,
                          _BenefitsCard(
                            tilePadding: benefitTilePadding,
                            iconSize: benefitIconSize,
                            horizontalPadding: benefitCardHorizontalPadding,
                            verticalPadding: benefitCardVerticalPadding,
                            iconGap: benefitIconGap,
                            titleSize: benefitTitleSize,
                            subtitleSize: benefitSubtitleSize,
                            titleSubtitleGap: benefitTitleSubtitleGap,
                          ),
                        ),
                        SizedBox(height: benefitsButtonGap),
                        _animated(
                          6,
                          FilledButton(
                            onPressed: _openSignup,
                            style: FilledButton.styleFrom(
                              minimumSize: Size.fromHeight(buttonMinHeight),
                              padding: EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: buttonVerticalPadding,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Flexible(
                                  child: Text(
                                    AppStrings.getStarted,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: buttonIconSize,
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: buttonPromptGap),
                        _animated(
                          7,
                          AccountPrompt(
                            question: AppStrings.alreadyHaveAccount,
                            actionLabel: AppStrings.login,
                            onPressed: _openLogin,
                            compact: densePrompt,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _IllustrationCard extends StatelessWidget {
  const _IllustrationCard({
    required this.height,
    required this.padding,
    required this.radius,
    required this.innerRadius,
  });

  final double height;
  final double padding;
  final double radius;
  final double innerRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.lightGreen],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryShadow(0.12),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: SizedBox(
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(innerRadius),
          child: const VegetableMarketIllustration(),
        ),
      ),
    );
  }
}

class _BenefitsCard extends StatelessWidget {
  const _BenefitsCard({
    required this.tilePadding,
    required this.iconSize,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.iconGap,
    required this.titleSize,
    required this.subtitleSize,
    required this.titleSubtitleGap,
  });

  final double tilePadding;
  final double iconSize;
  final double horizontalPadding;
  final double verticalPadding;
  final double iconGap;
  final double titleSize;
  final double subtitleSize;
  final double titleSubtitleGap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          _BenefitTile(
            icon: Icons.trending_up_rounded,
            title: AppStrings.benefitSales,
            subtitle: AppStrings.benefitSalesDetail,
            verticalPadding: tilePadding,
            iconSize: iconSize,
            iconGap: iconGap,
            titleSize: titleSize,
            subtitleSize: subtitleSize,
            titleSubtitleGap: titleSubtitleGap,
          ),
          const _BenefitDivider(),
          _BenefitTile(
            icon: Icons.account_balance_wallet_rounded,
            title: AppStrings.benefitUdhaar,
            subtitle: AppStrings.benefitUdhaarDetail,
            verticalPadding: tilePadding,
            iconSize: iconSize,
            iconGap: iconGap,
            titleSize: titleSize,
            subtitleSize: subtitleSize,
            titleSubtitleGap: titleSubtitleGap,
          ),
          const _BenefitDivider(),
          _BenefitTile(
            icon: Icons.inventory_2_rounded,
            title: AppStrings.benefitStock,
            subtitle: AppStrings.benefitStockDetail,
            verticalPadding: tilePadding,
            iconSize: iconSize,
            iconGap: iconGap,
            titleSize: titleSize,
            subtitleSize: subtitleSize,
            titleSubtitleGap: titleSubtitleGap,
          ),
        ],
      ),
    );
  }
}

class _BenefitDivider extends StatelessWidget {
  const _BenefitDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, color: AppColors.softBorder);
  }
}

class _BenefitTile extends StatelessWidget {
  const _BenefitTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.verticalPadding,
    required this.iconSize,
    required this.iconGap,
    required this.titleSize,
    required this.subtitleSize,
    required this.titleSubtitleGap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final double verticalPadding;
  final double iconSize;
  final double iconGap;
  final double titleSize;
  final double subtitleSize;
  final double titleSubtitleGap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: Row(
        children: [
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(iconSize * 0.31),
            ),
            child: Icon(icon, size: iconSize * 0.48, color: AppColors.primary),
          ),
          SizedBox(width: iconGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: titleSize,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkText,
                  ),
                ),
                SizedBox(height: titleSubtitleGap),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: subtitleSize,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
