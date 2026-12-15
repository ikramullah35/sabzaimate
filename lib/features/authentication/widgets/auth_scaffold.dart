import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Shared scaffold for the Sign Up, Login and OTP screens.
///
/// Handles the soft decorative background, safe areas, keyboard-aware
/// scrolling and a consistent back button.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.child,
    this.showBackButton = true,
    this.onBack,
  });

  final Widget child;
  final bool showBackButton;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    // The sign-in artwork is light-only, so it keeps the light theme.
    return Theme(
      data: AppTheme.light,
      child: Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          const Positioned.fill(child: _AuthBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double minHeight = constraints.maxHeight > 34
                    ? constraints.maxHeight - 34
                    : 0;
                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: minHeight),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (showBackButton)
                              SizedBox(
                                height: 48,
                                child: Row(
                                  children: [
                                    _CircleBackButton(
                                      onTap:
                                          onBack ??
                                          () => Navigator.of(context).maybePop(),
                                    ),
                                    const Spacer(),
                                  ],
                                ),
                              )
                            else
                              const SizedBox(height: 8),
                            const SizedBox(height: 6),
                            child,
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _CircleBackButton extends StatelessWidget {
  const _CircleBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.border, width: 1.2),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            Icons.arrow_back_rounded,
            size: 21,
            color: AppColors.darkText,
          ),
        ),
      ),
    );
  }
}

class _AuthBackground extends StatelessWidget {
  const _AuthBackground();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -150,
            right: -120,
            child: _Blob(
              size: 340,
              color: AppColors.lightGreen,
              opacity: 0.95,
            ),
          ),
          Positioned(
            top: -30,
            left: -90,
            child: _Blob(
              size: 190,
              color: AppColors.primary,
              opacity: 0.06,
            ),
          ),
          Positioned(
            bottom: -140,
            left: -100,
            child: _Blob(
              size: 280,
              color: AppColors.lightGreen,
              opacity: 0.75,
            ),
          ),
          Positioned(
            bottom: 90,
            right: -70,
            child: _Blob(
              size: 150,
              color: AppColors.primary,
              opacity: 0.05,
            ),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: 0),
          ],
          stops: const [0.35, 1],
        ),
      ),
    );
  }
}
