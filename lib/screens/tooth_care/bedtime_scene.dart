import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:smiley_toothy/custom_widgets/porcelain_tooth.dart';

/// Draw the same little bedroom in the care game and on the home screen.
class BedtimeScene extends StatefulWidget {
  const BedtimeScene({
    super.key,
    required this.asleep,
    this.onToggle,
    required this.label,
  });
  final bool asleep;
  final VoidCallback? onToggle;
  final String label;

  @override
  State<BedtimeScene> createState() => _BedtimeSceneState();
}

class _BedtimeSceneState extends State<BedtimeScene>
    with SingleTickerProviderStateMixin {
  double _pull = 0;
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.reset();
    } else if (!_breath.isAnimating) {
      _breath.repeat();
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: widget.label,
      button: widget.onToggle != null,
      child: GestureDetector(
        key: const ValueKey('bed-lamp'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onToggle,
        onVerticalDragUpdate:
            widget.asleep
                ? null
                : (e) {
                  setState(
                    () => _pull = (_pull - e.delta.dy / 92).clamp(0.0, 1.0),
                  );
                },
        onVerticalDragCancel: () => setState(() => _pull = 0),
        onVerticalDragEnd:
            widget.asleep
                ? null
                : (e) {
                  if (_pull > .42 || (e.primaryVelocity ?? 0) < -180) {
                    widget.onToggle?.call();
                  }
                  setState(() => _pull = 0);
                },
        child: RepaintBoundary(
          child: FittedBox(
            child: SizedBox.square(
              dimension: 360,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: widget.asleep ? 1.0 : _pull),
                duration:
                    reduced
                        ? Duration.zero
                        : Duration(milliseconds: _pull > 0 ? 65 : 950),
                curve: Curves.easeInOutCubic,
                child: Image.asset(
                  'assets/image/normal.png',
                  excludeFromSemantics: true,
                ),
                builder:
                    (context, sleep, face) => AnimatedBuilder(
                      animation: _breath,
                      child: face,
                      builder: (context, face) {
                        final phase = _breath.value;
                        final rise = math.sin(phase * math.pi * 2);
                        return CustomPaint(
                          painter: _Bed(sleep, phase, false),
                          foregroundPainter: _Bed(sleep, phase, true),
                          child: Stack(
                            children: [
                              Positioned(
                                left: 38,
                                top: 55 + 2 * sleep - rise * 3,
                                width: 284,
                                height: 284 * 624 / 720,
                                child: PorcelainTooth(
                                  child: CustomPaint(
                                    foregroundPainter: _Lids(sleep),
                                    child: face,
                                  ),
                                ),
                              ),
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

// Cover the two eyes in normal.png, leaving its smile and brows intact.
class _Lids extends CustomPainter {
  const _Lids(this.closed);
  final double closed;
  @override
  void paint(Canvas c, Size size) {
    if (closed == 0) return;
    c.scale(size.width / 720);
    for (final x in [266.0, 453.0]) {
      final eye = Rect.fromCenter(
        center: Offset(x, 226),
        width: 124,
        height: 125,
      );
      c.save();
      c.clipPath(Path()..addOval(eye));
      final y = 154 + 70 * closed;
      final lid =
          Path()
            ..moveTo(x - 62, y)
            ..quadraticBezierTo(x, y + 34, x + 62, y);
      final under = 293 - 69 * closed;
      c.drawPath(
        Path.from(lid)
          ..lineTo(x + 62, 154)
          ..lineTo(x - 62, 154)
          ..close()
          ..moveTo(x - 62, under)
          ..quadraticBezierTo(x, under + 34, x + 62, under)
          ..lineTo(x + 62, 300)
          ..lineTo(x - 62, 300)
          ..close(),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xffe4f4fc), Colors.white, Color(0xffecf8ff)],
          ).createShader(eye),
      );
      c.drawPath(
        lid,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..color = const Color(0xff193362),
      );
      c.restore();
      c.drawOval(
        Rect.fromCenter(
          center: Offset(x + (x < 360 ? -38 : 38), 286),
          width: 88,
          height: 46,
        ),
        Paint()
          ..color =
              Color.lerp(Colors.transparent, const Color(0xaaff93af), closed)!
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }
  }

  @override
  bool shouldRepaint(_Lids old) => old.closed != closed;
}

class _Bed extends CustomPainter {
  const _Bed(this.sleep, this.phase, this.front);
  final double sleep, phase;
  final bool front;
  Paint fill(Color color) => Paint()..color = color;
  Paint shade(Rect r, List<Color> colors) =>
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(r);
  void pill(Canvas c, Rect r, double radius, List<Color> colors) => c.drawRRect(
    RRect.fromRectAndRadius(r, Radius.circular(radius)),
    shade(r, colors),
  );

  @override
  void paint(Canvas c, Size size) {
    final breath = math.sin(phase * 2 * math.pi);
    const wood = [Color(0xffd49bfb), Color(0xff8456c2), Color(0xff492880)];
    const trim = [Color(0xfffff8cd), Color(0xffffce67), Color(0xffcd7731)];
    if (!front) {
      // A round window, a crescent and small pools of light behind the pillow.
      const sky = Rect.fromLTWH(31, 10, 298, 300);
      c.drawOval(
        sky,
        shade(sky, const [
          Color(0xff17174f),
          Color(0xff574da7),
          Color(0xffb0b4ff),
        ]),
      );
      c.drawOval(
        sky,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = const Color(0x80cccfff),
      );
      c.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addOval(
            Rect.fromCircle(center: const Offset(181, 42), radius: 20),
          ),
          Path()..addOval(
            Rect.fromCircle(center: const Offset(190, 34), radius: 18),
          ),
        ),
        fill(const Color(0xffffdc82)),
      );
      for (var i = 0; i < 19; i++) {
        final x = 75.0 + (i * 83) % 206, y = 34.0 + (i * 47) % 97;
        final dot = Offset(x, y);
        if ((dot - sky.center).distance < 144 &&
            (dot - const Offset(181, 42)).distance > 25) {
          c.drawCircle(
            dot,
            1.6 + math.sin(i + phase * math.pi * 2),
            fill(const Color(0xfff8eeff)),
          );
        }
      }
      pill(c, const Rect.fromLTWH(31, 100, 298, 231), 46, wood);
      pill(c, const Rect.fromLTWH(46, 111, 268, 196), 36, const [
        Color(0xffac90ed),
        Color(0xff5f48b9),
      ]);
      for (final x in [30.0, 305.0]) {
        pill(c, Rect.fromLTWH(x, 103, 25, 199), 12, wood);
        final knob = Rect.fromCircle(center: Offset(x + 12, 104), radius: 16);
        c.drawOval(knob, shade(knob, trim));
      }
      pill(c, const Rect.fromLTWH(58, 90, 244, 136), 48, const [
        Color(0xffffffff),
        Color(0xffe7deff),
        Color(0xffa49eda),
      ]);
      c.drawRRect(
        RRect.fromLTRBR(68, 99, 292, 212, const Radius.circular(40)),
        Paint()
          ..color = const Color(0xffc6baf5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      return;
    }

    final top = 244 - 35 * sleep - 3 * breath;
    final quilt =
        Path()
          ..moveTo(34, top + 24)
          ..quadraticBezierTo(35, top - 2, 60, top)
          ..cubicTo(110, top + 7, 130, top - 13, 180, top - 13)
          ..cubicTo(232, top - 13, 245, top + 7, 300, top)
          ..quadraticBezierTo(327, top - 2, 326, top + 24)
          ..lineTo(332, 292)
          ..quadraticBezierTo(334, 332, 297, 334)
          ..lineTo(63, 334)
          ..quadraticBezierTo(26, 332, 28, 292)
          ..close();
    c.drawShadow(quilt, const Color(0xff22185d), 8, false);
    c.drawPath(
      quilt,
      shade(quilt.getBounds(), const [
        Color(0xff9ff4ff),
        Color(0xff3e99ff),
        Color(0xff2440b8),
      ]),
    );
    c.save();
    c.clipPath(quilt);
    final thread =
        Paint()
          ..color = Colors.white.withValues(alpha: .19)
          ..strokeWidth = 2;
    for (int i = -4; i < 10; i++) {
      final x = 54.0 * i;
      c.drawLine(Offset(x, top), Offset(x + 180, top + 180), thread);
      c.drawLine(Offset(x, top), Offset(x - 180, top + 180), thread);
    }
    c.drawPath(
      quilt,
      Paint()
        ..color = const Color(0xffc7f7ff)
        ..strokeWidth = 24
        ..style = PaintingStyle.stroke,
    );
    c.restore();
    final y = (top + 326) / 2;
    final badge = Rect.fromCircle(center: Offset(180, y), radius: 22);
    c.drawOval(badge, shade(badge, trim));
    c.drawPath(
      Path()
        ..moveTo(180, y + 11)
        ..cubicTo(153, y - 6, 174, y - 16, 180, y - 6)
        ..cubicTo(186, y - 16, 207, y - 6, 180, y + 11),
      fill(const Color(0xffec5687)),
    );
    // Lamp and sleep bubbles stay luminous when the room dims.
    if (sleep > 0) {
      c.drawRRect(
        RRect.fromLTRBR(28, 87, 332, 332, const Radius.circular(50)),
        shade(const Rect.fromLTRB(28, 87, 332, 138), [
          const Color(0x00202066),
          const Color(0xff202066).withValues(alpha: .13 * sleep),
        ]),
      );
    }
    c.drawLine(
      const Offset(77, 5),
      const Offset(77, 55),
      Paint()
        ..color = const Color(0xffffd77f)
        ..strokeWidth = 3,
    );
    final lamp = Offset(77, 57 + breath * 2);
    c.drawCircle(
      lamp,
      65,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xffffcd60).withValues(alpha: .75 * (1 - sleep)),
            const Color(0x00ffe09f),
          ],
        ).createShader(Rect.fromCircle(center: lamp, radius: 65)),
    );
    c.drawCircle(
      lamp + const Offset(0, 10),
      10,
      fill(
        Color.lerp(const Color(0xfffff7d0), const Color(0xffa49dd2), sleep)!,
      ),
    );
    final light = Rect.fromCenter(center: lamp, width: 52, height: 33);
    c.drawPath(
      Path()
        ..moveTo(51, lamp.dy + 10)
        ..lineTo(63, lamp.dy - 18)
        ..quadraticBezierTo(77, lamp.dy - 24, 91, lamp.dy - 18)
        ..lineTo(103, lamp.dy + 10)
        ..quadraticBezierTo(77, lamp.dy + 16, 51, lamp.dy + 10),
      shade(light, [
        Color.lerp(const Color(0xffffae42), const Color(0xff805bbb), sleep)!,
        Color.lerp(const Color(0xffffe589), const Color(0xffbda8ff), sleep)!,
      ]),
    );
    if (sleep > 0) {
      for (int i = 0; i < 3; i++) {
        final u = (phase + i / 3) % 1;
        final x = 250 + 43 * u + math.sin(u * 6) * 6,
            y = 102 - 87 * u,
            r = 9 + 9 * u;
        final line =
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = 3.7
              ..color = Colors.white.withValues(
                alpha: sleep * math.sin(math.pi * u),
              );
        c.drawPath(
          Path()
            ..moveTo(x, y)
            ..lineTo(x + r, y)
            ..lineTo(x, y + r)
            ..lineTo(x + r, y + r),
          line,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Bed old) =>
      old.sleep != sleep || old.phase != phase || old.front != front;
}
