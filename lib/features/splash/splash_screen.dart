import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/services/lang_controller.dart';
import '../authentication/auth_gate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _progressController;
  late final AnimationController _exitController;

  late final Animation<double> _bgFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _leafScale;
  late final Animation<double> _leafFade;
  late final Animation<double> _nameFade;
  late final Animation<Offset> _nameSlide;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _loaderFade;
  late final Animation<double> _exitFade;
  late final Animation<double> _exitScale;

  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _bgFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.20, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(parent: _introController, curve: const Interval(0.08, 0.42, curve: Curves.easeOutCubic)),
    );
    _logoFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.08, 0.36, curve: Curves.easeOut),
    );
    _leafScale = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(parent: _introController, curve: const Interval(0.22, 0.56, curve: Curves.easeOutBack)),
    );
    _leafFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.22, 0.48, curve: Curves.easeOut),
    );
    _nameFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.40, 0.66, curve: Curves.easeOut),
    );
    _nameSlide = Tween<Offset>(begin: const Offset(0, 0.22), end: Offset.zero).animate(
      CurvedAnimation(parent: _introController, curve: const Interval(0.40, 0.70, curve: Curves.easeOutCubic)),
    );
    _taglineFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.58, 0.82, curve: Curves.easeOut),
    );
    _taglineSlide = Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero).animate(
      CurvedAnimation(parent: _introController, curve: const Interval(0.58, 0.84, curve: Curves.easeOutCubic)),
    );
    _loaderFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.70, 0.92, curve: Curves.easeOut),
    );
    _exitFade = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInCubic),
    );
    _exitScale = Tween<double>(begin: 1.0, end: 0.985).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInCubic),
    );

    _introController.forward();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final Stopwatch sw = Stopwatch()..start();

    // Firebase is already initialized in main() — splash just waits for the
    // minimum visible duration so the animation completes gracefully.
    const int minVisibleMs = 1900;
    final int remaining = minVisibleMs - sw.elapsedMilliseconds;
    if (remaining > 0) {
      await Future<void>.delayed(Duration(milliseconds: remaining));
    }
    if (!mounted || _navigated) return;
    if (_introController.status == AnimationStatus.forward) {
      await _introController.forward();
    }
    if (!mounted || _navigated) return;
    await _exitController.forward();
    if (!mounted || _navigated) return;
    _goToApp();
  }

  void _goToApp() {
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
          return const AuthGate();
        },
        transitionsBuilder: (BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
          final Animation<double> curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.01, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _introController.dispose();
    _progressController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color bg = Color(0xFF16834A);
    return Scaffold(
      backgroundColor: bg,
      body: FadeTransition(
        opacity: _bgFade,
        child: ColoredBox(
          color: bg,
          child: SizedBox.expand(
            child: SafeArea(
              child: AnimatedBuilder(
                animation: _exitController,
                builder: (BuildContext context, Widget? child) {
                  return Opacity(
                    opacity: _exitFade.value,
                    child: Transform.scale(
                      scale: _exitScale.value,
                      child: child,
                    ),
                  );
                },
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double w = constraints.maxWidth;
                    final double h = constraints.maxHeight;
                    final double logoSize = (w * 0.28).clamp(96.0, 132.0);
                    final double nameSize = (w * 0.095).clamp(32.0, 44.0);
                    final double taglineSize = (w * 0.038).clamp(12.5, 16.0);
                    final double loaderWidth = (w * 0.42).clamp(140.0, 220.0);

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        children: <Widget>[
                          const Spacer(flex: 5),
                          FadeTransition(
                            opacity: _logoFade,
                            child: ScaleTransition(
                              scale: _logoScale,
                              child: _SplashLogoMark(
                                size: logoSize,
                                leafScale: _leafScale,
                                leafFade: _leafFade,
                              ),
                            ),
                          ),
                          SizedBox(height: h * 0.04),
                          SlideTransition(
                            position: _nameSlide,
                            child: FadeTransition(
                              opacity: _nameFade,
                              child: Text(
                                'SabziMate',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: nameSize,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SlideTransition(
                            position: _taglineSlide,
                            child: FadeTransition(
                              opacity: _taglineFade,
                              child: TrText(
                                'Your Daily Khata, Made Simple.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.90),
                                  fontSize: taglineSize,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0.2,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: h * 0.05),
                          FadeTransition(
                            opacity: _loaderFade,
                            child: _LoadingBar(width: loaderWidth, controller: _progressController),
                          ),
                          const Spacer(flex: 6),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashLogoMark extends StatelessWidget {
  const _SplashLogoMark({
    required this.size,
    required this.leafScale,
    required this.leafFade,
  });

  final double size;
  final Animation<double> leafScale;
  final Animation<double> leafFade;

  @override
  Widget build(BuildContext context) {
    final double radius = size * 0.28;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.08),
            blurRadius: 2,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: Center(
        child: FadeTransition(
          opacity: leafFade,
          child: ScaleTransition(
            scale: leafScale,
            child: Icon(
              Icons.eco_rounded,
              color: const Color(0xFF16834A),
              size: size * 0.52,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingBar extends StatelessWidget {
  const _LoadingBar({required this.width, required this.controller});
  final double width;
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    const double height = 4.0;
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Stack(
          children: <Widget>[
            Container(color: Colors.white.withValues(alpha: 0.22)),
            AnimatedBuilder(
              animation: controller,
              builder: (BuildContext context, Widget? child) {
                const double segment = 0.34;
                final double t = Curves.easeInOutCubic.transform(controller.value);
                final double start = -segment + (1 + segment * 2) * t;
                return LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double maxW = constraints.maxWidth;
                    final double left = start * maxW;
                    final double segW = maxW * segment;
                    return Stack(
                      children: <Widget>[
                        Positioned(
                          left: left,
                          top: 0,
                          bottom: 0,
                          width: segW,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(height),
                              gradient: LinearGradient(
                                colors: <Color>[
                                  Colors.white.withValues(alpha: 0.0),
                                  Colors.white.withValues(alpha: 0.95),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
