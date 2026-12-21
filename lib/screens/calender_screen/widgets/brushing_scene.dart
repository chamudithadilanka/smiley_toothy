import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/animated_tooth.dart';

import '../brushing_routine.dart';

const routinePaper = Color(0xfff3f7ff);
const routineInk = Color(0xff132d58);
const routineMuted = Color(0xff566988);

Color routineBlue(bool night) =>
    night ? const Color(0xff5146cd) : const Color(0xff155ae2);
Color skyColor(bool night) =>
    night ? const Color(0xff37327e) : const Color(0xff1972e6);

LinearGradient routineHeaderGradient(bool night) => LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [
    night ? const Color(0xff23275f) : const Color(0xff104ec5),
    skyColor(night),
  ],
);

/// A single clock drives the sky, character and tools. The ring reads the guide
/// clock separately, so stopping decorative motion never stops the countdown.
class BrushingScene extends StatefulWidget {
  const BrushingScene({
    super.key,
    required this.night,
    this.action,
    this.progress,
    this.paused = false,
    this.done = false,
    this.missed = false,
  });

  final bool night, paused, done, missed;
  final BrushAction? action;
  final Animation<double>? progress;

  @override
  State<BrushingScene> createState() => _BrushingSceneState();
}

class _BrushingSceneState extends State<BrushingScene>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  void _sync() {
    if (widget.paused || MediaQuery.disableAnimationsOf(context)) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BrushingScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final night = widget.night;
    final action = widget.action;
    final guide = action != null;
    final face = switch (action) {
      null when widget.done => ToothStatus.happy,
      null when widget.missed => ToothStatus.sad,
      null ||
      BrushAction.night ||
      BrushAction.paste ||
      BrushAction.tongue => null,
      BrushAction.finish => ToothStatus.happy,
      _ => ToothStatus.normal,
    };
    final image = switch (action) {
      null => 'smile_teeth_with_brush',
      BrushAction.paste => null,
      BrushAction.night => 'moon',
      _ => 'normal',
    };
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              skyColor(night),
              night ? const Color(0xff5146a8) : const Color(0xff309cf1),
              night ? const Color(0xff8272df) : const Color(0xff63d3f8),
            ],
          ),
        ),
        child: CustomPaint(
          painter: _Sky(_clock, night, widget.done),
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  if (!guide)
                    Positioned.fill(
                      child: FractionalTranslation(
                        translation: const Offset(0.46, -0.24),
                        child: FractionallySizedBox(
                          widthFactor: 0.44,
                          heightFactor: 0.44,
                          child: AnimatedBuilder(
                            animation: _clock,
                            child: Image.asset(
                              'assets/image/${night ? "moon" : "sun"}.png',
                              excludeFromSemantics: true,
                            ),
                            builder:
                                (_, child) => Transform.rotate(
                                  angle:
                                      math.sin(_clock.value * 2 * math.pi) *
                                      (night ? 0.1 : 0.32),
                                  child: child,
                                ),
                          ),
                        ),
                      ),
                    ),
                  if (widget.progress != null)
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: AnimatedBuilder(
                          animation: widget.progress!,
                          builder:
                              (_, __) => CircularProgressIndicator(
                                value: widget.progress!.value,
                                strokeWidth: 7,
                                strokeCap: StrokeCap.round,
                                backgroundColor: Colors.white30,
                                color: const Color(0xffffdf71),
                              ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration:
                          MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 350),
                      transitionBuilder:
                          (child, animation) => FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: Tween(begin: 0.83, end: 1.0).animate(
                                CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutBack,
                                ),
                              ),
                              child: child,
                            ),
                          ),
                      child: AnimatedBuilder(
                        key: ValueKey((action, face)),
                        animation: _clock,
                        child: CustomPaint(
                          foregroundPainter:
                              guide ? _Tools(_clock, action) : null,
                          child: Center(
                            child:
                                image == null
                                    ? null
                                    : FractionallySizedBox(
                                      widthFactor:
                                          guide
                                              ? 0.72
                                              : widget.done
                                              ? 1
                                              : 0.84,
                                      heightFactor:
                                          guide
                                              ? 0.72
                                              : widget.done
                                              ? 1
                                              : 0.84,
                                      child:
                                          face != null
                                              ? ToothFace(
                                                status: face,
                                                clock: _clock,
                                              )
                                              : Image.asset(
                                                'assets/image/$image.png',
                                                fit: BoxFit.contain,
                                                excludeFromSemantics: true,
                                              ),
                                    ),
                          ),
                        ),
                        builder: (_, child) {
                          final phase = 2 * math.pi * _clock.value;
                          return FractionalTranslation(
                            translation: Offset(
                              0,
                              -0.025 - 0.027 * math.sin(phase * 2),
                            ),
                            child: Transform.rotate(
                              angle: 0.052 * math.sin(phase),
                              child: child,
                            ),
                          );
                        },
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

class _Sky extends CustomPainter {
  _Sky(this.clock, this.night, this.done) : super(repaint: clock);
  final Animation<double> clock;
  final bool night, done;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final phase = clock.value * 2 * math.pi;
    final paint = Paint();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final glow = Rect.fromCircle(
      center: size.center(Offset.zero),
      // Fade to transparent where the scene meets the toolbar.
      radius: h * 0.5,
    );
    canvas.drawOval(
      glow,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x65ffffff), Color(0x00ffffff)],
        ).createShader(glow),
    );
    for (var i = 0; i < 16; i++) {
      final x = w * ((i * 0.618 + 0.04) % 1) + 5 * math.sin(phase + i);
      final y =
          h * (0.06 + 0.8 * ((i * 0.37 + 0.14) % 1)) + 6 * math.cos(phase + i);
      final r = 3.0 + i % 5 + 2 * math.sin(phase * 2 + i);
      if (i % 3 == 0 || night || done) {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(0.25 * math.sin(phase + i));
        paint.color = i.isEven ? const Color(0xffffe995) : Colors.white70;
        final star =
            Path()
              ..moveTo(0, -r)
              ..quadraticBezierTo(0, 0, r, 0)
              ..quadraticBezierTo(0, 0, 0, r)
              ..quadraticBezierTo(0, 0, -r, 0)
              ..quadraticBezierTo(0, 0, 0, -r);
        canvas.drawPath(star, paint);
        canvas.restore();
      } else {
        canvas.drawCircle(Offset(x, y), r, paint..color = Colors.white24);
        canvas.drawCircle(
          Offset(x - r * 0.3, y - r * 0.3),
          r * 0.24,
          paint..color = Colors.white70,
        );
      }
    }
    for (final back in [true, false]) {
      final swell = (back ? 12 : 5) * math.sin(phase + (back ? 0 : 1));
      final base = h - (back ? 43 : 26);
      final wave =
          Path()
            ..moveTo(0, base + swell)
            ..cubicTo(
              w * 0.23,
              base - 22,
              w * 0.3,
              h + 7,
              w * 0.56,
              h - 9 + (back ? -14 : 0),
            )
            ..cubicTo(w * 0.79, h - 18, w * 0.81, base - 24, w, base - swell)
            ..lineTo(w, h + 1)
            ..lineTo(0, h + 1)
            ..close();
      canvas.drawPath(
        wave,
        paint..color = back ? Colors.white24 : routinePaper,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Sky old) =>
      night != old.night || done != old.done || clock != old.clock;
}

class _Tools extends CustomPainter {
  _Tools(this.clock, this.action) : super(repaint: clock);
  final Animation<double> clock;
  final BrushAction action;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 240);
    final phase = clock.value * math.pi * 2;
    final stroke = math.sin(phase * 6);
    switch (action) {
      case BrushAction.paste:
        _paste(canvas, phase);
      case BrushAction.rinse:
        _water(canvas, phase);
      case BrushAction.floss:
        final y = 144 + 9 * math.sin(phase * 4);
        canvas.drawPath(
          Path()
            ..moveTo(54, 124)
            ..quadraticBezierTo(120, y + 28, 186, 124),
          Paint()
            ..color = const Color(0xff794eb4)
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke,
        );
        for (final x in [54.0, 186.0]) {
          canvas.drawCircle(
            Offset(x, 124),
            10,
            Paint()..color = const Color(0xffffa6cc),
          );
          canvas.drawCircle(Offset(x, 124), 4, Paint()..color = Colors.white);
        }
      case BrushAction.left || BrushAction.right || BrushAction.all:
        final left =
            action == BrushAction.left ||
            action == BrushAction.all && math.cos(phase) < 0;
        if (left) {
          canvas.translate(240, 0);
          canvas.scale(-1, 1);
        }
        _brush(
          canvas,
          Offset(165 + 6 * stroke, 123 + 6 * math.cos(phase * 6)),
          0.92,
          flip: true,
        );
      case BrushAction.top:
        _brush(canvas, Offset(101 + 17 * stroke, 46), 0.08, flip: true);
      case BrushAction.inside:
        _brush(
          canvas,
          Offset(111 + 13 * stroke, 160 + 4 * math.cos(phase * 6)),
          0.56,
        );
      case BrushAction.tongue:
        canvas.drawPath(
          Path()
            ..moveTo(109, 124)
            ..quadraticBezierTo(120, 129, 131, 124)
            ..cubicTo(134, 148, 106, 148, 109, 124),
          Paint()..color = const Color(0xffed5270),
        );
        canvas.drawLine(
          const Offset(120, 128),
          const Offset(120, 135),
          Paint()
            ..color = const Color(0xffae274d)
            ..strokeWidth = 1.5,
        );
        _brush(canvas, Offset(108, 142 + 7 * math.sin(phase * 4)), 0.88);
      case BrushAction.night || BrushAction.finish:
        break;
    }
    canvas.restore();
  }

  void _brush(Canvas c, Offset center, double angle, {bool flip = false}) {
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(angle);
    c.scale(0.88);
    if (flip) c.scale(1, -1);
    final p = Paint();
    for (var i = 0; i < 7; i++) {
      final x = -16.0 + i * 5;
      c.drawRRect(
        RRect.fromLTRBR(x, -20, x + 5, 0, const Radius.circular(2)),
        p..color = i.isEven ? const Color(0xffaef8ff) : const Color(0xff32c0df),
      );
    }
    c.drawRRect(
      RRect.fromLTRBR(-20, -4, 104, 9, const Radius.circular(7)),
      p..color = const Color(0xff087870),
    );
    c.drawRRect(
      RRect.fromLTRBR(-20, -5, 104, 6, const Radius.circular(7)),
      p..color = const Color(0xff31e3b6),
    );
    c.drawRRect(
      RRect.fromLTRBR(39, -6, 100, 3, const Radius.circular(5)),
      p..color = const Color(0xff047d88),
    );
    c.drawLine(
      const Offset(-14, -2),
      const Offset(24, -2),
      p
        ..color = Colors.white70
        ..strokeWidth = 2,
    );
    c.restore();
  }

  void _paste(Canvas c, double phase) {
    _brush(c, const Offset(88, 161), 0);
    final amount = 0.5 - 0.5 * math.cos(2 * phase);
    final p = Paint()..color = Colors.white;
    c.drawRRect(
      RRect.fromLTRBR(
        72,
        140 - 12 * amount,
        106,
        142,
        const Radius.circular(8),
      ),
      p,
    );
    c.save();
    c.translate(87, 119 - 10 * amount);
    c.rotate(0.64);
    c.drawRRect(RRect.fromLTRBR(-9, -16, 9, 0, const Radius.circular(4)), p);
    final tube =
        Path()
          ..moveTo(-16, -13)
          ..lineTo(-24, -86)
          ..lineTo(24, -86)
          ..lineTo(16, -13)
          ..close();
    c.drawPath(tube, p..color = const Color(0xfff5fcff));
    c.drawRect(
      const Rect.fromLTRB(-18, -61, 18, -27),
      p..color = const Color(0xff2271ed),
    );
    c.drawRRect(
      RRect.fromLTRBR(-25, -87, 25, -81, const Radius.circular(2)),
      p..color = const Color(0xffa4d7ff),
    );
    c.drawLine(
      const Offset(0, -53),
      const Offset(0, -35),
      p
        ..color = Colors.white
        ..strokeWidth = 6,
    );
    c.drawLine(const Offset(-9, -44), const Offset(9, -44), p);
    c.restore();
  }

  void _water(Canvas c, double phase) {
    c.save();
    c.translate(63, 150 + 4 * math.sin(phase * 3));
    c.rotate(0.12 * math.sin(phase * 3));
    final cup =
        Path()
          ..moveTo(-22, -23)
          ..lineTo(22, -23)
          ..lineTo(16, 23)
          ..lineTo(-16, 23)
          ..close();
    final p = Paint()..color = const Color(0xffdeefff);
    c.drawPath(cup, p);
    final wave =
        Path()
          ..moveTo(-18, -11)
          ..quadraticBezierTo(0, -11 + 7 * math.sin(phase * 5), 18, -11)
          ..lineTo(13, 20)
          ..lineTo(-13, 20)
          ..close();
    c.drawPath(wave, p..color = const Color(0xff139be8));
    c.drawCircle(const Offset(-7, 2), 3, p..color = Colors.white70);
    c.drawCircle(const Offset(4, 10), 2, p);
    c.restore();
  }

  @override
  bool shouldRepaint(_Tools old) => action != old.action || clock != old.clock;
}
