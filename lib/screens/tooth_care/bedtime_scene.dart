import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:smiley_toothy/custom_widgets/porcelain_tooth.dart';
import '../../service/tooth_rewards.dart';
import 'sheet_art.dart';

/// Draw the same little bedroom in the care game and on the home screen.
class BedtimeScene extends StatefulWidget {
  const BedtimeScene({
    super.key,
    required this.asleep,
    required this.sheet,
    this.onToggle,
    required this.label,
  });
  final bool asleep;
  final BedSheet sheet;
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
                          foregroundPainter: _Bed(
                            sleep,
                            phase,
                            true,
                            widget.sheet,
                          ),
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
  const _Bed(
    this.sleep,
    this.phase,
    this.front, [
    this.sheet = BedSheet.original,
  ]);
  final BedSheet sheet;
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

  Paint _edge(Color color, double width) =>
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width
        ..color = color;

  void _star(Canvas c, Offset center, double radius, Color color) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final p =
          center +
          Offset.fromDirection(
            math.pi * (i / 5 - .5),
            radius * (i.isEven ? 1 : .53),
          );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    c.drawPath(path, fill(color));
    c.drawPath(path, _edge(color, radius * .24));
  }

  void _frame(Canvas c) {
    const gold = [Color(0xfffff7c9), Color(0xffffd575), Color(0xffc3773a)];
    const lilac = [Color(0xffedcfff), Color(0xff9674d9), Color(0xff513695)];
    // The curved shoulders meet the two bedposts behind the pillow.
    final arch =
        Path()
          ..moveTo(42, 260)
          ..lineTo(42, 108)
          ..quadraticBezierTo(44, 63, 98, 66)
          ..cubicTo(139, 66, 127, 23, 180, 23)
          ..cubicTo(233, 23, 221, 66, 262, 66)
          ..quadraticBezierTo(316, 63, 318, 108)
          ..lineTo(318, 260)
          ..close();
    c.drawShadow(arch, const Color(0xff181438), 7, false);
    c.drawPath(arch, _edge(const Color(0xff593d9e), 21));
    c.drawPath(arch, _edge(const Color(0xffbd97fa), 16));
    c.drawPath(arch, _edge(const Color(0xffffdf93), 6));
    c.drawPath(
      arch,
      shade(arch.getBounds(), const [
        Color(0xff7060bf),
        Color(0xff413590),
        Color(0xff292357),
      ]),
    );
    const crest = Offset(180, 51);
    c.drawCircle(
      crest,
      34,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x99ffd977), Color(0x00ffca73)],
        ).createShader(Rect.fromCircle(center: crest, radius: 34)),
    );
    _star(c, crest + const Offset(0, 2), 16, const Color(0xffbd7245));
    _star(c, crest, 16, const Color(0xffffdd78));
    c.drawCircle(const Offset(177, 47), 3, fill(const Color(0xfffff7cb)));
    for (final sign in [-1, 1]) {
      for (int i = 0; i < 3; i++) {
        c.drawCircle(
          Offset(180 + sign * (28.0 + 10 * i), 56.0 + i * 5),
          2.5 - i * .45,
          fill(const Color(0xfff8e3bd)),
        );
      }
    }

    // Plump cushion and inset piping.
    const pillow = Rect.fromLTWH(49, 85, 262, 154);
    final cushion = RRect.fromRectAndRadius(pillow, const Radius.circular(44));
    c.drawRRect(
      cushion.shift(const Offset(0, 7)),
      fill(const Color(0x66332273)),
    );
    c.drawRRect(
      cushion,
      shade(pillow, const [
        Color(0xfffffaff),
        Color(0xffefe8ff),
        Color(0xffbaa9ec),
      ]),
    );
    c.drawRRect(cushion.deflate(8), _edge(const Color(0xffc4b1ef), 2));
    c.drawRRect(cushion.deflate(10), _edge(Colors.white70, 2));
    for (final x in [41.0, 319.0]) {
      final post = Rect.fromLTWH(x - 12, 113, 24, 170);
      c.drawRRect(
        RRect.fromRectAndRadius(post, const Radius.circular(10)),
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0xff8d62cc),
              Color(0xffedceff),
              Color(0xffa37bdf),
              Color(0xff6744ad),
            ],
          ).createShader(post),
      );
      pill(c, Rect.fromLTWH(x - 15, 119, 30, 9), 4, gold);
      final knob = Rect.fromCircle(center: Offset(x, 107), radius: 16);
      c.drawOval(
        knob,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.35, -.5),
            radius: .8,
            colors: gold,
          ).createShader(knob),
      );
      c.drawCircle(Offset(x - 5, 100), 3, fill(Colors.white70));
    }
    // Shorter, inset rear feet sit in shadow behind the front pair.
    for (final rear in [true, false]) {
      final bottom = rear ? 343.0 : 356.0;
      final width = rear ? 20.0 : 28.0;
      for (final sign in [-1, 1]) {
        final x = 180.0 + sign * (rear ? 69 : 121);
        c.drawOval(
          Rect.fromCenter(
            center: Offset(x, bottom - 1),
            width: width + 14,
            height: 6,
          ),
          fill(const Color(0x55201850))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
        );
        final leg = Rect.fromLTRB(x - width / 2, 307, x + width / 2, bottom);
        c.drawRRect(
          RRect.fromRectAndRadius(leg, const Radius.circular(6)),
          Paint()
            ..shader = LinearGradient(
              colors:
                  rear
                      ? const [
                        Color(0xff39256a),
                        Color(0xff8761bd),
                        Color(0xff432776),
                      ]
                      : const [
                        Color(0xff6340a4),
                        Color(0xffd4a4ff),
                        Color(0xff7849ba),
                      ],
            ).createShader(leg),
        );
        pill(c, Rect.fromLTWH(leg.left, bottom - 7, width, 7), 3, gold);
      }
    }
    pill(c, const Rect.fromLTWH(32, 275, 296, 51), 23, lilac);
  }

  void _blanket(Canvas c, double top, {bool preview = false}) {
    // Keep the hem anchored to the mattress while the fold rises with Toothy.
    Path fold(double offset) =>
        Path()
          ..moveTo(39, top + offset)
          ..cubicTo(
            78,
            top + offset + 8,
            119,
            top + offset - 11,
            180,
            top + offset - 11,
          )
          ..cubicTo(
            241,
            top + offset - 11,
            282,
            top + offset + 8,
            321,
            top + offset,
          );
    final quilt =
        fold(0)
          ..quadraticBezierTo(330, top + 1, 331, top + 19)
          ..lineTo(337, 285)
          ..quadraticBezierTo(340, 317, 306, 318)
          ..quadraticBezierTo(180, 326, 54, 318)
          ..quadraticBezierTo(20, 317, 23, 285)
          ..lineTo(29, top + 19)
          ..quadraticBezierTo(30, top + 1, 39, top)
          ..close();
    if (!preview) c.drawShadow(quilt, const Color(0xff241857), 6, false);
    c.drawPath(quilt, _edge(const Color(0xff392e91), 5));
    c.drawPath(quilt, shade(quilt.getBounds(), sheet.fabric));
    c.save();
    c.clipPath(quilt);
    // Satin highlights over the soft channels of the duvet.
    for (final x in [58.0, 119.0, 180.0, 241.0, 302.0]) {
      final channel = Rect.fromLTRB(x - 31, top, x + 31, 326);
      c.drawRect(
        channel,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0x1f242585),
              Color(0x20ffffff),
              Color(0x00ffffff),
              Color(0x24201b72),
            ],
          ).createShader(channel),
      );
    }
    final y = (top + 319) / 2;
    for (final sign in [-1, 1]) {
      for (final (dx, dy, r) in [
        (57.0, -6.0, 6.0),
        (92.0, 9.0, 4.0),
        (118.0, -9.0, 7.0),
      ]) {
        _star(c, Offset(180 + sign * dx, y + dy), r, const Color(0xffffecae));
        c.drawCircle(
          Offset(180 + sign * (dx + 9), y - dy),
          2,
          fill(Colors.white70),
        );
      }
    }
    final hem =
        Path()
          ..moveTo(24, 294)
          ..quadraticBezierTo(25, 309, 56, 310)
          ..quadraticBezierTo(180, 318, 304, 310)
          ..quadraticBezierTo(335, 309, 336, 294);
    c.drawPath(hem, _edge(const Color(0x99bbdfff), 2));
    c.restore();

    c.drawPath(fold(5), _edge(const Color(0x553b428a), 25));
    c.drawPath(
      fold(2),
      _edge(Color.lerp(sheet.fabric[1], Colors.white, .4)!, 24),
    );
    c.drawPath(fold(-1), _edge(const Color(0xfffffbf6), 20));
    c.drawPath(
      fold(3),
      _edge(Color.lerp(sheet.fabric[1], Colors.white, .65)!, 3),
    );

    if (sheet != BedSheet.original) {
      c.save();
      c.translate(180, y);
      sheet.drawPatch(c);
      c.restore();
      return;
    }

    // A padded heart patch with a cream embroidered edge.
    final heart =
        Path()
          ..moveTo(180, y + 20)
          ..cubicTo(177, y + 20, 156, y + 4, 156, y - 7)
          ..cubicTo(156, y - 21, 173, y - 25, 180, y - 14)
          ..cubicTo(187, y - 25, 204, y - 21, 204, y - 7)
          ..cubicTo(204, y + 4, 183, y + 20, 180, y + 20)
          ..close();
    c.drawShadow(heart, const Color(0xff302174), 4, false);
    c.drawPath(heart, _edge(const Color(0xffffefc0), 6));
    c.drawPath(
      heart,
      shade(heart.getBounds(), const [
        Color(0xffffa9cb),
        Color(0xffff608e),
        Color(0xffcf3475),
      ]),
    );
    c.drawOval(Rect.fromLTWH(163, y - 15, 9, 5), fill(Colors.white70));
  }

  @override
  void paint(Canvas c, Size size) {
    final breath = math.sin(phase * 2 * math.pi);
    if (!front) {
      _frame(c);
      return;
    }

    _blanket(c, 242 - 22 * sleep - 2.5 * breath);
    // Lamp and sleep bubbles stay luminous when the room dims.
    if (sleep > 0) {
      c.drawRRect(
        RRect.fromLTRBR(28, 87, 332, 332, const Radius.circular(50)),
        shade(const Rect.fromLTRB(28, 87, 332, 138), [
          const Color(0x00202066),
          const Color(0xff202066).withValues(alpha: .05 * sleep),
        ]),
      );
    }
    final lamp = Offset(77, 57 + breath * 2);
    final stem =
        Path()
          ..moveTo(41, 93)
          ..lineTo(41, 42)
          ..cubicTo(41, 15, 77, 15, 77, lamp.dy - 17);
    c.drawPath(stem, _edge(const Color(0xff946143), 6));
    c.drawPath(stem, _edge(const Color(0xffffde90), 3.5));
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
    pill(
      c,
      Rect.fromCenter(center: lamp - const Offset(0, 20), width: 14, height: 9),
      4,
      const [Color(0xffffecc3), Color(0xffd38d41)],
    );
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
    c.drawPath(
      Path()
        ..moveTo(52, lamp.dy + 10)
        ..quadraticBezierTo(77, lamp.dy + 16, 102, lamp.dy + 10),
      _edge(const Color(0xffffe2ac), 3),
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
      old.sleep != sleep ||
      old.phase != phase ||
      old.front != front ||
      old.sheet != sheet;
}

/// Use the actual quilt and stitching for the wardrobe swatches.
class SheetPreview extends CustomPainter {
  const SheetPreview(this.sheet);
  final BedSheet sheet;

  @override
  void paint(Canvas c, Size size) {
    final scale = math.min(size.width / 334, size.height / 126);
    c.save();
    c.translate(size.width / 2, size.height / 2);
    c.scale(scale);
    c.translate(-180, -267);
    _Bed(0, 0, true, sheet)._blanket(c, 230, preview: true);
    c.restore();
  }

  @override
  bool shouldRepaint(SheetPreview old) => old.sheet != sheet;
}
