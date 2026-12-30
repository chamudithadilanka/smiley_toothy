import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:smiley_toothy/custom_widgets/porcelain_tooth.dart';
import 'package:flutter/services.dart';
import '../../../service/hive_service.dart';
import '../../../color_theme/color_theme.dart';
import '../../../l10n/localization_service.dart';
import '../../register_screen/register_screen.dart';
import '../../catch_up_screen/onboarding_guide_screen.dart';
import '../../nav_bar_with_main_screen/main_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _intro = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.status != AnimationStatus.dismissed) return;
    _intro.duration =
        MediaQuery.disableAnimationsOf(context)
            ? const Duration(milliseconds: 450)
            : const Duration(milliseconds: 2400);
    _intro.forward().then((_) {
      if (!mounted) return;
      final next =
          HivService.isRegistered()
              ? const MainScreenWithNavBar()
              : HivService.hasSeenGuide
              ? const RegisterScreen()
              : const OnboardingGuideScreen(firstLaunch: true);

      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration:
              MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 350),
          pageBuilder: (_, _, _) => next,
          transitionsBuilder:
              (_, animation, _, child) =>
                  FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Animation<double> clock =
        MediaQuery.disableAnimationsOf(context)
            ? kAlwaysCompleteAnimation
            : _intro;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: kMainBackgroundBlueDark,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF17AAFF),
                kMainBackgroundBlueNormal,
                Color(0xFF1841DB),
              ],
              stops: [0, .5, 1],
            ),
          ),
          child: CustomPaint(
            painter: _Backdrop(clock),
            child: SafeArea(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FractionallySizedBox(
                    alignment: const Alignment(0, -.16),
                    heightFactor: .76,
                    child: Center(
                      child: SizedBox.square(
                        dimension: 480,
                        child: FittedBox(
                          child: SizedBox.square(
                            dimension: 360,
                            child: _Brand(clock),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(0, .84),
                    child: Semantics(
                      label: context.tr('loading'),
                      child: CustomPaint(
                        size: const Size(48, 20),
                        painter: _LoadingDots(clock),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _gold = Color(0xFFFFE575);

class _Brand extends StatelessWidget {
  const _Brand(this.clock);

  final Animation<double> clock;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _Shine(clock),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          AnimatedBuilder(
            animation: clock,
            child: PorcelainTooth.asset(
              'assets/image/splash_screen_teeth.png',
              width: 250,
            ),
            builder: (_, child) {
              final t = clock.value;
              final pop = const Interval(
                0,
                .32,
                curve: Curves.easeOutBack,
              ).transform(t);
              final bob = math.sin(t * 3 * math.pi);
              // Centre the visible tooth, accounting for transparent PNG margins.
              return Transform.translate(
                offset: Offset(0, -64 + 42 * (1 - pop) - 6 * bob),
                child: Transform.rotate(
                  angle: -.17 * (1 - pop) + .048 * bob,
                  child: Transform.scale(scale: .35 + .65 * pop, child: child),
                ),
              );
            },
          ),
          Positioned(
            top: 251,
            child: AnimatedBuilder(
              animation: clock,
              child: const Text.rich(
                TextSpan(
                  text: 'Smiley\u2009',
                  children: [
                    TextSpan(text: 'Toothy', style: TextStyle(color: _gold)),
                  ],
                ),
                semanticsLabel: 'Smiley Toothy',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 41,
                  height: 1.2,
                  letterSpacing: -1.3,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: Color(0x330938B2),
                      offset: Offset(0, 4),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
              builder: (_, child) {
                final reveal = const Interval(
                  .15,
                  .43,
                  curve: Curves.easeOutCubic,
                ).transform(clock.value);
                return Opacity(
                  opacity: reveal,
                  child: Transform.translate(
                    offset: Offset(0, 22 * (1 - reveal)),
                    child: child,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Backdrop extends CustomPainter {
  _Backdrop(this.clock) : super(repaint: clock);
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final unit = size.shortestSide;
    final t = clock.value;
    final paint = Paint();
    for (final (x, y, radius) in const [
      (.09, .21, .05),
      (.17, .13, .014),
      (.92, .09, .10),
      (.95, .52, .022),
      (.05, .76, .082),
      (.80, .82, .04),
    ]) {
      final center = Offset(x * w, y * h - t * unit * .07);
      final r = radius * unit;
      canvas.drawCircle(center, r, paint..color = const Color(0x15FFFFFF));
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r * .78),
        3.6,
        .75,
        false,
        paint
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * .09
          ..color = const Color(0x73FFFFFF),
      );
      paint.style = PaintingStyle.fill;
    }

    for (final direction in [-1, 1]) {
      final wave = direction * (.07 + .025 * math.sin(t * math.pi * 2)) * h;
      final y = h * (direction == 1 ? .95 : .935);
      final path =
          Path()
            ..moveTo(0, y + wave / 2)
            ..cubicTo(w * .38, y - wave, w * .7, y + wave, w, y - wave / 2)
            ..lineTo(w, h)
            ..lineTo(0, h)
            ..close();
      canvas.drawPath(path, paint..color = const Color(0x1FC0F7FF));
    }
  }

  @override
  bool shouldRepaint(_Backdrop oldDelegate) => oldDelegate.clock != clock;
}

class _Shine extends CustomPainter {
  _Shine(this.clock) : super(repaint: clock);
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    const center = Offset(180, 124);
    final paint = Paint();
    const halo = RadialGradient(colors: [Color(0xB56DF7FF), Color(0x006DF7FF)]);
    final bounds = Rect.fromCircle(center: center, radius: 177);
    canvas.drawOval(bounds, paint..shader = halo.createShader(bounds));
    paint.shader = null;

    final reveal = const Interval(.08, .36, curve: Curves.easeOut).transform(t);
    for (final (x, y, radius, color) in const [
      (73.0, 94.0, 15.0, _gold),
      (90.0, 62.0, 6.0, Colors.white),
      (291.0, 70.0, 18.0, Colors.white),
      (310.0, 90.0, 6.0, _gold),
      (276.0, 198.0, 12.0, _gold),
      (66.0, 179.0, 7.0, Colors.white),
    ]) {
      final pulse = math.sin(4 * math.pi * t + x);
      final r = radius * reveal * (.88 + .23 * pulse);
      canvas.save();
      canvas.translate(x, y - 4 * pulse);
      canvas.rotate(.16 * pulse);
      final star =
          Path()
            ..moveTo(0, -r)
            ..quadraticBezierTo(r * .12, -r * .12, r * .82, 0)
            ..quadraticBezierTo(r * .12, r * .12, 0, r)
            ..quadraticBezierTo(-r * .12, r * .12, -r * .82, 0)
            ..quadraticBezierTo(-r * .12, -r * .12, 0, -r);
      canvas.drawPath(star, paint..color = color);
      canvas.restore();
    }

    final smile = const Interval(
      .36,
      .65,
      curve: Curves.easeInOutCubic,
    ).transform(t);
    final path =
        Path()
          ..moveTo(122, 311)
          ..quadraticBezierTo(180, 340, 238, 311)
          ..quadraticBezierTo(184, 355, 122, 311);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(122, 310, 116 * smile, 35));
    canvas.drawPath(path, paint..color = _gold);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Shine oldDelegate) => oldDelegate.clock != clock;
}

class _LoadingDots extends CustomPainter {
  _LoadingDots(this.clock) : super(repaint: clock);
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final t = clock.value;
      final lift =
          math.max(0.0, math.sin((t * 6 - i * .28) * math.pi)) *
          (1 - const Interval(.9, 1).transform(t));
      canvas.drawCircle(
        Offset(8.0 + 16 * i, 13 - 6 * lift),
        3.5 + lift,
        Paint()..color = Color.lerp(Colors.white70, _gold, lift)!,
      );
    }
  }

  @override
  bool shouldRepaint(_LoadingDots oldDelegate) => oldDelegate.clock != clock;
}
