import 'dart:math' as math;
import 'package:flutter/material.dart';

enum Activity {
  play(Icons.sports_esports_rounded, Color(0xff6850d5)),
  feed(Icons.restaurant_rounded, Color(0xffc74b23)),
  wash(Icons.water_drop_rounded, Color(0xff027bbb)),
  style(Icons.checkroom_rounded, Color(0xffc3367c)),
  sleep(Icons.bedtime_rounded, Color(0xff484593));

  const Activity(this.icon, this.color);
  final IconData icon;
  final Color color;
}

enum Treat { apple, melon, carrot }

/// The window, furniture and rug use a 400 by 470 stage. Extend the walls
/// beyond it on wide screens without stretching the props.
class RoomArt extends CustomPainter {
  const RoomArt(this.room, this.accent);
  final Activity room;
  final Color accent;
  @override
  bool shouldRepaint(RoomArt old) => room != old.room || accent != old.accent;

  @override
  void paint(Canvas c, Size size) {
    final scale = size.height / 470;
    final horizontal = math.min(scale, size.width / 400);
    final half = size.width / horizontal / 2;
    c.translate(size.width / 2, 0);
    c.scale(horizontal, scale);
    c.translate(-200, 0);
    final edge = 200 - half;
    final width = half * 2;
    Color tint(double t) => Color.lerp(Colors.white, accent, t)!;
    Paint color(int v) => Paint()..color = Color(v);
    Paint shade(Rect r, List<Color> colors) =>
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ).createShader(r);
    void box(Rect r, double radius, List<Color> colors) => c.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(radius)),
      shade(r, colors),
    );
    void line(Offset a, Offset b, int v, double w) => c.drawLine(
      a,
      b,
      color(v)
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round,
    );
    final night = room == Activity.sleep;
    final wall = Rect.fromLTWH(edge, 0, width, 340);
    c.drawRect(
      wall,
      shade(
        wall,
        night
            ? const [Color(0xff26265c), Color(0xff6256ae)]
            : [tint(.15), tint(.05), tint(.27)],
      ),
    );
    for (double x = 200.0 - 48 * (half / 48).ceil(); x < 200 + half; x += 48) {
      line(Offset(x, 0), Offset(x, 336), night ? 0x0bffffff : 0x38ffffff, 2);
    }
    if (room == Activity.wash) {
      for (double y = 8; y < 333; y += 48) {
        line(Offset(edge, y), Offset(edge + width, y), 0x66ffffff, 2);
      }
    }
    final floor = Rect.fromLTWH(edge, 335, width, 135);
    c.drawRect(
      floor,
      shade(
        floor,
        night
            ? const [Color(0xff44397a), Color(0xff7866bb)]
            : room == Activity.wash
            ? [tint(.34), tint(.12)]
            : const [Color(0xffe9aa79), Color(0xffffdbab)],
      ),
    );
    for (int j = -(width / 80).ceil(); j <= width / 80; j++) {
      line(
        Offset(200 + 48.0 * j, 335),
        Offset(200 + 99.0 * j, 470),
        0x181f164a,
        2,
      );
    }
    box(
      Rect.fromLTWH(edge, 319, width, 19),
      0,
      night ? [tint(.61), tint(.83)] : [Colors.white, tint(.18)],
    );
    final sky = RRect.fromRectAndCorners(
      const Rect.fromLTWH(83, 21, 234, 244),
      topLeft: const Radius.circular(122),
      topRight: const Radius.circular(122),
      bottomLeft: const Radius.circular(18),
      bottomRight: const Radius.circular(18),
    );
    c.drawRRect(sky.inflate(11).shift(const Offset(0, 7)), color(0x21702874));
    c.drawRRect(sky.inflate(10), color(0xfffffbef));
    c.drawRRect(sky.inflate(3), color(0xffbba7b6));
    c.save();
    c.clipRRect(sky);
    final glass = room == Activity.style;
    c.drawRect(
      sky.outerRect,
      shade(
        sky.outerRect,
        night
            ? const [Color(0xff191841), Color(0xff6264cd)]
            : glass
            ? const [Color(0xffa1d6ef), Color(0xffedfaff)]
            : const [Color(0xff57c5ff), Color(0xffbef8ff), Color(0xfffff7cd)],
      ),
    );
    if (glass) {
      for (final x in [110.0, 154.0, 266.0]) {
        line(
          Offset(x, 260),
          Offset(x + 136, 20),
          0x68ffffff,
          x == 110 ? 32 : 12,
        );
      }
    } else {
      if (!night) {
        c.drawCircle(const Offset(247, 77), 35, color(0x44fff9a6));
        c.drawCircle(const Offset(247, 77), 24, color(0xffffdf62));
        for (final point in [const Offset(132, 80), const Offset(286, 133)]) {
          for (int j = -1; j < 2; j++) {
            c.drawCircle(
              point + Offset(24.0 * j, j == 0 ? -10 : 0),
              j == 0 ? 23 : 16,
              color(0xfff6feff),
            );
          }
        }
      }
      for (int i = 0; i < 3; i++) {
        final hill = Rect.fromLTWH(12.0 + 104 * i, 176.0 + i * 14, 189, 143);
        c.drawOval(
          hill,
          shade(
            hill,
            night
                ? [tint(.88), tint(.77)]
                : const [Color(0xff7fdec1), Color(0xff33b292)],
          ),
        );
      }
      line(const Offset(200, 12), const Offset(200, 266), 0xfffffbef, 7);
      line(const Offset(76, 122), const Offset(320, 122), 0xfffffbef, 7);
    }
    c.restore();
    box(const Rect.fromLTWH(58, 258, 284, 18), 9, const [
      Color(0xfffffff7),
      Color(0xffedd8c8),
    ]);
    if (glass) {
      for (int i = 0; i <= 8; i++) {
        final p =
            const Offset(200, 138) +
            Offset.fromDirection(math.pi + i * math.pi / 8, 122);
        c.drawCircle(p, 10, color(0x77ffca67));
        c.drawCircle(p, 6, color(0xfffffff3));
      }
    } else if (!night && room != Activity.wash) {
      // Pendant lamp with a warm glass globe.
      line(const Offset(342, 0), const Offset(342, 63), 0xff866481, 3);
      c.drawCircle(const Offset(342, 96), 21, color(0xffffec9a));
      const lamp = Rect.fromLTWH(305, 55, 74, 46);
      c.drawPath(
        Path()
          ..moveTo(305, 99)
          ..quadraticBezierTo(310, 49, 342, 55)
          ..quadraticBezierTo(374, 49, 379, 99)
          ..quadraticBezierTo(342, 107, 305, 99),
        shade(lamp, [tint(.38), accent]),
      );
      box(const Rect.fromLTWH(303, 95, 78, 9), 5, const [
        Color(0xffffe78c),
        Color(0xffffae45),
      ]);
    }
    if (!night) {
      c.drawOval(const Rect.fromLTWH(7, 344, 88, 15), color(0x214a2457));
      for (int i = -2; i <= 2; i++) {
        c.save();
        c.translate(48, 290);
        c.rotate(i * .53);
        final leaf = Rect.fromLTWH(
          -13,
          -91 + i.abs() * 13,
          27,
          87 - i.abs() * 13,
        );
        c.drawOval(
          leaf,
          shade(
            leaf,
            i.isEven
                ? const [Color(0xff64e9a7), Color(0xff008782)]
                : const [Color(0xffa2e96b), Color(0xff22ac87)],
          ),
        );
        line(Offset(0, leaf.top + 15), const Offset(0, -2), 0x70e1ffc6, 2);
        c.restore();
      }
      box(const Rect.fromLTWH(16, 281, 65, 70), 22, const [
        Color(0xffffefa4),
        Color(0xffff9459),
      ]);
      box(const Rect.fromLTWH(10, 276, 77, 17), 8, const [
        Color(0xfffff4c9),
        Color(0xffffbd6e),
      ]);
      box(const Rect.fromLTWH(320, 237, 95, 106), 15, [tint(.12), tint(.38)]);
      for (int j = 0; j < 2; j++) {
        box(Rect.fromLTWH(326, 249 + j * 44, 78, 38), 9, [
          Colors.white,
          tint(.14),
        ]);
        c.drawCircle(Offset(358, 269 + j * 44), 5, color(0xffec9a5d));
      }
      box(const Rect.fromLTWH(312, 226, 106, 16), 8, const [
        Color(0xffffd798),
        Color(0xffd68861),
      ]);
      for (int j = 0; j < 2; j++) {
        final top = 177.0 + j * 14;
        box(Rect.fromLTWH(331.0 + j * 31, top, 26, 226 - top), 9, [
          Colors.white,
          j == 0 ? const Color(0xff25c6cd) : const Color(0xffff82af),
        ]);
        box(Rect.fromLTWH(337.0 + j * 31, top - 8, 14, 10), 3, [
          tint(.5),
          accent,
        ]);
      }
    }
    if (room != Activity.feed) {
      const mat = Rect.fromLTWH(38, 337, 324, 99);
      c.drawOval(mat.shift(const Offset(0, 6)), color(0x353b215e));
      c.drawOval(mat, shade(mat, [tint(.72), accent]));
      c.drawOval(
        mat.deflate(8),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white54,
      );
      c.drawOval(
        const Rect.fromLTWH(109, 365, 182, 31),
        color(0x40241f68)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }
    if (room == Activity.feed) {
      c.drawOval(const Rect.fromLTWH(22, 365, 356, 114), color(0xffac634b));
      const table = Rect.fromLTWH(20, 350, 360, 114);
      c.drawOval(
        table,
        shade(table, const [Color(0xffffecd1), Color(0xffffb774)]),
      );
      c.drawOval(table.deflate(12), color(0xfffcfaf3));
      c.drawOval(table.deflate(20), color(0xffffe3da));
    }
  }
}

class ShowerArt extends CustomPainter {
  ShowerArt(this.clock, this.center, this.scale, this.running)
    : super(repaint: clock);
  final Animation<double> clock;
  final Offset center;
  final double scale;
  final bool running;

  @override
  void paint(Canvas c, Size size) {
    final hose =
        Path()
          ..moveTo(size.width / 2, -165)
          ..cubicTo(
            size.width / 2,
            center.dy * .55,
            center.dx,
            center.dy * .25,
            center.dx,
            center.dy - 12 * scale,
          );
    final pen =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
    void stroke(Path path, double width, Color color) => c.drawPath(
      path,
      pen
        ..color = color
        ..strokeWidth = width * scale,
    );
    stroke(hose, 16, const Color(0xff376291));
    stroke(hose, 12, const Color(0xff75b3df));
    stroke(hose.shift(Offset(-3 * scale, 0)), 3, const Color(0xffebffff));

    c.save();
    c.translate(center.dx, center.dy);
    c.scale(scale);
    final head =
        Path()
          ..moveTo(-72, 12)
          ..quadraticBezierTo(0, -63, 72, 12)
          ..close();
    c.drawShadow(head, const Color(0x8834588b), 5, false);
    c.drawPath(
      head,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xff255597),
            Color(0xff82e8ff),
            Color(0xff239dd5),
            Color(0xff184992),
          ],
          stops: [0, .38, .72, 1],
        ).createShader(head.getBounds()),
    );
    c.drawOval(
      const Rect.fromLTWH(-73, 2, 146, 21),
      Paint()..color = const Color(0xffcafaff),
    );
    c.drawOval(
      const Rect.fromLTWH(-69, 6, 138, 15),
      Paint()..color = const Color(0xff24629e),
    );
    c.drawPath(
      Path()
        ..moveTo(-33, -4)
        ..quadraticBezierTo(-17, -15, 2, -16),
      pen
        ..strokeWidth = 4
        ..color = Colors.white70,
    );
    final drop = Paint()..color = Colors.white;
    final extent = math.max(48.0, (size.height * .85 - center.dy) / scale - 19);
    for (int i = -5; i <= 5; i++) {
      final x = i * 11.0;
      c.drawCircle(Offset(x, 14), 2, drop..color = Colors.white);
      if (!running) continue;
      final end = Offset(x * 1.52, 19 + extent);
      c.drawLine(
        Offset(x, 18),
        end,
        pen
          ..strokeWidth = 3
          ..color = const Color(0x3037cfff),
      );
      for (int j = 0; j < 7; j++) {
        final t = (clock.value + j / 7 + i * .037) % 1;
        final f = t * (.5 + .5 * t);
        final p = Offset(
          x * (1 + .52 * f) + math.sin(i + j * 4.0) * f * 5,
          19 + f * extent,
        );
        final v = Offset(i * .32, 5 + 12 * t);
        c.drawLine(
          p,
          p + v,
          pen
            ..strokeWidth = 4
            ..color = const Color(0xc218baff),
        );
        c.drawLine(
          p,
          p + v * .73,
          pen
            ..strokeWidth = 1.8
            ..color = Colors.white,
        );
      }
      final u = (2 * clock.value + i * .37) % 1;
      final splash =
          end + Offset((i.isEven ? 1 : -1) * 22 * u, -108 * u * (1 - u));
      c.drawCircle(splash, 4 * (1 - u), drop..color = Colors.white);
      if (i.isEven) {
        c.drawOval(
          Rect.fromCenter(center: end, width: 8 + u * 29, height: 3 + u * 7),
          pen
            ..strokeWidth = 2
            ..color = Colors.white.withValues(alpha: 1 - u),
        );
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(ShowerArt old) =>
      old.clock != clock ||
      old.center != center ||
      old.running != running ||
      old.scale != scale;
}

class Crumbs extends CustomPainter {
  const Crumbs(this.food, this.progress, this.mouth);
  final Offset mouth;
  final Treat food;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final color = switch (food) {
      Treat.apple => const Color(0xffea405e),
      Treat.melon => const Color(0xffff737b),
      Treat.carrot => const Color(0xffff9c28),
    };
    final paint = Paint();
    for (int i = 0; i < 10; i++) {
      final p = ((progress - .29 - (i % 3) * .014) / .28).clamp(0.0, 1.0);
      if (p == 0 || p == 1) continue;
      final x = (i.isEven ? 1 : -1) * (13 + math.sqrt(p) * (16 + 4 * i));
      final y = p * (87 * p - 30 - (i % 4) * 16);
      paint.color = (i % 3 == 0 ? const Color(0xffffe5a9) : color).withValues(
        alpha: 1 - p * p,
      );
      canvas.drawCircle(mouth + Offset(x, y), (2 + i % 3) * (1 - p), paint);
    }
  }

  @override
  bool shouldRepaint(Crumbs old) =>
      old.progress != progress || old.food != food || old.mouth != mouth;
}

class FruitArt extends CustomPainter {
  const FruitArt(this.fruit);
  final Treat fruit;
  @override
  bool shouldRepaint(FruitArt old) => old.fruit != fruit;
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 80);
    Paint solid(int v) => Paint()..color = Color(v);
    Paint round(Color a, Color b) =>
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.45, -.52),
            radius: .9,
            colors: [a, b],
          ).createShader(const Rect.fromLTWH(9, 15, 64, 59));
    c.drawOval(
      const Rect.fromLTWH(16, 68, 49, 8),
      solid(0x2c6e2d45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    switch (fruit) {
      case Treat.apple:
        c.drawLine(
          const Offset(39, 30),
          const Offset(45, 9),
          solid(0xff713348)
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round,
        );
        c.drawPath(
          Path()
            ..moveTo(41, 20)
            ..quadraticBezierTo(25, 24, 18, 5)
            ..quadraticBezierTo(40, 3, 41, 20),
          solid(0xff26b16c),
        );
        c.drawPath(
          Path()
            ..moveTo(40, 24)
            ..cubicTo(1, -1, -2, 67, 28, 73)
            ..quadraticBezierTo(40, 69, 51, 73)
            ..cubicTo(80, 71, 83, 1, 40, 24),
          round(const Color(0xffff9892), const Color(0xffe3134d)),
        );
        c.drawOval(const Rect.fromLTWH(17, 28, 10, 15), solid(0x9cffffff));
      case Treat.melon:
        c.save();
        c.translate(40, 35);
        c.rotate(-.24);
        for (final (r, v) in [
          (36.0, 0xff009470),
          (31.0, 0xffb0ff95),
          (27.0, 0xffff4e6e),
        ]) {
          c.drawArc(
            Rect.fromCircle(center: Offset.zero, radius: r),
            0,
            math.pi,
            true,
            solid(v),
          );
        }
        for (int i = -1; i < 2; i++) {
          c.drawOval(
            Rect.fromCenter(
              center: Offset(13.0 * i, i == 0 ? 16 : 9),
              width: 4,
              height: 7,
            ),
            solid(0xff603753),
          );
        }
        c.restore();
      case Treat.carrot:
        c.save();
        c.translate(40, 40);
        c.rotate(.7);
        for (int i = -1; i <= 1; i++) {
          c.save();
          c.rotate(.44 * i);
          c.drawOval(const Rect.fromLTWH(-6, -43, 12, 30), solid(0xff21b575));
          c.restore();
        }
        c.drawPath(
          Path()
            ..moveTo(-3, 38)
            ..quadraticBezierTo(-35, -20, 0, -21)
            ..quadraticBezierTo(35, -20, 3, 38)
            ..quadraticBezierTo(0, 43, -3, 38),
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xffff8937), Color(0xffffca46), Color(0xfffa6b29)],
            ).createShader(const Rect.fromLTWH(-17, -15, 34, 50)),
        );
        for (final y in [-8.0, 4.0, 17.0]) {
          c.drawLine(
            Offset(-11 + y * .21, y),
            Offset(-3 + y * .21, y),
            solid(0xffec6120)
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round,
          );
        }
        c.restore();
    }
  }
}
