import 'enamel.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// All tool dimensions are relative to the same 360-unit board as the enamel.
class WashEffects extends CustomPainter {
  WashEffects({
    required this.clock,
    required this.position,
    required this.paste,
    required this.rinse,
    required this.clean,
  }) : super(repaint: clock);
  final Animation<double> clock;
  final Offset? position;
  final bool clean;
  final Color paste;
  final double rinse;

  @override
  void paint(Canvas c, Size size) {
    final t = clock.value * 2 * math.pi;
    c.save();
    c.scale(size.width / 360);
    for (int i = 0; i < 12; i++) {
      final p =
          Offset(180, 180) +
          Offset.fromDirection(i * math.pi / 6, 159 + 7 * math.sin(i + t));
      if (i % 3 == 0 || clean) {
        sparkle(
          c,
          p,
          (clean ? 13 : 8) + 4 * math.sin(t * 3 + i),
          i.isEven ? Colors.white : const Color(0xffffef87),
        );
      } else {
        bubble(c, p, 4 + 3 * math.sin(t + i));
      }
    }
    if (position != null) {
      final contact = position! * 360;
      for (int i = 0; i < 6; i++) {
        final spread = (clock.value * 5 + i / 6) % 1;
        final shift = Offset(
          (i.isEven ? 1 : -1) * (16 + 24 * spread),
          -36 * spread,
        );
        bubble(c, contact + shift, 6 * (1 - spread), tint: paste);
      }
      c.save();
      c.translate(contact.dx, contact.dy);
      final turn = Curves.easeInOut.transform(
        ((contact.dx - 134) / 106).clamp(0.0, 1.0),
      );
      c.rotate(.45 + turn * (math.pi - .9) + math.sin(t * 5) * .08);
      drawBrush(c, paste: paste);
      c.restore();
    }
    if (rinse > 0 && rinse < 1) _water(c, rinse);
    if (clean) {
      for (int i = 0; i < 5; i++) {
        final a = t * 3 + i * 2;
        final point =
            const [
              Offset(103, 125),
              Offset(242, 231),
              Offset(176, 103),
              Offset(113, 256),
              Offset(266, 170),
            ][i];
        sparkle(c, point, 9 + 8 * math.cos(a), const Color(0xff36d6ff));
        sparkle(c, point, 7 + 6 * math.cos(a), Colors.white);
      }
    }
    c.restore();
  }

  static void drawBrush(Canvas c, {Color? paste}) {
    final p = Paint();
    void pill(Rect r, List<Color> colors) {
      p.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ).createShader(r);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(20)), p);
      p.shader = null;
    }

    c.drawLine(
      const Offset(-21, 23),
      const Offset(156, 23),
      Paint()
        ..color = const Color(0x27153874)
        ..strokeWidth = 28
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    pill(const Rect.fromLTWH(-15, 11, 180, 17), const [
      Colors.white,
      Color(0xff8ccfff),
    ]);
    pill(const Rect.fromLTWH(67, 5, 105, 29), const [
      Color(0xff87fff0),
      Color(0xff04d7c9),
      Color(0xff047ca4),
    ]);
    for (int i = 0; i < 6; i++) {
      pill(Rect.fromLTWH(82 + i * 8, 11, 4, 15), const [
        Color(0xcfffffff),
        Color(0x752489b3),
      ]);
    }
    for (int i = 0; i < 9; i++) {
      final x = -32.0 + 7.4 * i;
      final tip = -10.0 - 3 * math.cos(i * math.pi / 2);
      pill(
        Rect.fromLTRB(x, tip, x + 7.6, 18),
        i % 3 == 0
            ? const [Color(0xff7bfff9), Color(0xff158ccc)]
            : const [Colors.white, Color(0xff8fd5ff)],
      );
    }
    pill(const Rect.fromLTWH(-37, 10, 76, 20), const [
      Colors.white,
      Color(0xff87baff),
    ]);
    pill(const Rect.fromLTWH(-32, 14, 63, 12), const [
      Color(0xff2bf4e7),
      Color(0xff0395b6),
    ]);
    if (paste != null) {
      final ribbon =
          Path()
            ..moveTo(-32, -10)
            ..quadraticBezierTo(-32, -28, -8, -25)
            ..quadraticBezierTo(14, -23, 25, -30)
            ..quadraticBezierTo(36, -20, 27, -10)
            ..close();
      c.drawPath(
        ribbon,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      c.drawPath(
        ribbon,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(paste, Colors.white, .6)!,
              paste,
              Color.lerp(paste, Colors.black, .15)!,
            ],
          ).createShader(ribbon.getBounds()),
      );
      c.drawPath(
        Path()
          ..moveTo(-24, -17)
          ..quadraticBezierTo(-15, -23, 3, -20),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..color = Colors.white70
          ..strokeWidth = 3,
      );
    }
  }

  void _water(Canvas c, double v) {
    final y = -50 + v * 470;
    final wave =
        Path()
          ..moveTo(52, y - 115)
          ..lineTo(52, y);
    for (int x = 52; x <= 308; x += 4) {
      wave.lineTo(x.toDouble(), y + 8 * math.sin(x / 17 + v * 16));
    }
    wave.lineTo(308, y - 115);
    wave.close();
    c.save();
    c.clipRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(52, 14, 256, 320),
        const Radius.circular(65),
      ),
    );
    c.drawPath(
      wave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x0000eaff), Color(0x3846dfff), Color(0x68ebffff)],
        ).createShader(wave.getBounds()),
    );
    for (int i = 0; i < 36; i++) {
      final x = 60.0 + (i * 71) % 242;
      final dy = (i * 43) % 105;
      bubble(c, Offset(x, y - dy), 2 + (i % 6) * 1.0);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(WashEffects old) =>
      position != old.position ||
      paste != old.paste ||
      clean != old.clean ||
      rinse != old.rinse ||
      clock != old.clock;
}
