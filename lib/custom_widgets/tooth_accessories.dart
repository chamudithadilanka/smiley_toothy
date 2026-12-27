part of 'tooth_outfit.dart';

void _special(Canvas c, Headwear hat) {
  const gold = [Color(0xfffff1a2), Color(0xffffb124), Color(0xffef730a)];
  const violet = [Color(0xffaa83ff), Color(0xff5431c5), Color(0xff302175)];
  void shape(Path p, List<Color> colors) {
    c.drawShadow(p, const Color(0xff542248), 3, false);
    c.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(p.getBounds()),
    );
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = colors.last
        ..strokeWidth = 1.3,
    );
  }

  void gem(double x, double y, double r, Color color) {
    c.drawCircle(Offset(x, y), r, Paint()..color = color);
    c.drawCircle(
      Offset(x - r * .3, y - r * .32),
      r * .34,
      Paint()..color = Colors.white70,
    );
  }

  switch (hat) {
    case Headwear.crown:
      shape(
        Path()
          ..moveTo(-27, 4)
          ..lineTo(-34, -25)
          ..lineTo(-14, -12)
          ..lineTo(0, -32)
          ..lineTo(14, -12)
          ..lineTo(34, -25)
          ..lineTo(27, 4)
          ..quadraticBezierTo(0, -2, -27, 4)
          ..close(),
        gold,
      );
      for (final i in [-1, 0, 1]) {
        gem(34.0 * i, i == 0 ? -32 : -25, 3.8, const Color(0xffffd344));
        gem(
          18.0 * i,
          -7,
          i == 0 ? 5 : 3,
          i == 0 ? const Color(0xffeb2163) : const Color(0xff2186ef),
        );
      }
      break;
    case Headwear.flower:
      c.translate(-26, -4);
      for (var j = 0; j < 6; j++) {
        shape(Path()..addOval(const Rect.fromLTWH(-7, -21, 14, 21)), const [
          Color(0xfffffaf8),
          Color(0xffff95bc),
          Color(0xffe93878),
        ]);
        c.rotate(math.pi / 3);
      }
      gem(0, 0, 8, const Color(0xffffbc24));
      break;
    case Headwear.wizard:
      shape(
        Path()
          ..moveTo(-31, 0)
          ..quadraticBezierTo(-12, -61, 22, -51)
          ..quadraticBezierTo(10, -40, 31, 0)
          ..close(),
        violet,
      );
      shape(
        Path()
          ..moveTo(-28, -12)
          ..lineTo(26, -12)
          ..lineTo(28, -4)
          ..lineTo(-30, -4)
          ..close(),
        gold,
      );
      shape(Path()..addOval(const Rect.fromLTWH(-42, -7, 84, 14)), violet);
      _star(c, const Offset(1, -28), 9, const Color(0xffffdd58));
      gem(21, -51, 5, const Color(0xffffca3e));
      break;
    case Headwear.halo:
      const halo = Rect.fromLTWH(-35, -24, 70, 17);
      c.drawOval(
        halo,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = const Color(0xffffac06),
      );
      c.drawOval(
        halo.shift(const Offset(0, -1)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xfffffdb5),
      );
      _star(c, const Offset(31, -20), 10, Colors.white);
      break;
    default:
      break;
  }
}

void _star(Canvas c, Offset center, double r, Color color) {
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final o =
        center + Offset.fromDirection(i * math.pi / 4, i.isEven ? r : r * .34);
    if (i == 0) {
      path.moveTo(o.dx, o.dy);
    } else {
      path.lineTo(o.dx, o.dy);
    }
  }
  c.drawPath(path..close(), Paint()..color = color);
}

class _Evolution extends CustomPainter {
  const _Evolution(this.stage, {required this.showStars});
  final Growth stage;
  final bool showStars;
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 160);
    final radiant = stage == Growth.radiant;
    if (radiant) {
      c.drawCircle(
        const Offset(80, 80),
        78,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0x00ffda45), Color(0xbbffe67b), Color(0x00fff5b5)],
            stops: [.4, .81, 1],
          ).createShader(const Rect.fromLTWH(2, 2, 156, 156)),
      );
    }
    for (final flip in [false, true]) {
      c.save();
      if (flip) {
        c.translate(160, 0);
        c.scale(-1, 1);
      }
      if (stage.index >= Growth.wings.index) {
        final p =
            Path()
              ..moveTo(45, 87)
              ..quadraticBezierTo(20, 83, 3, 59)
              ..quadraticBezierTo(-1, 77, 12, 84)
              ..quadraticBezierTo(1, 88, 19, 98)
              ..quadraticBezierTo(13, 109, 45, 105)
              ..close();
        c.drawPath(
          p,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                radiant ? const Color(0xffffc13b) : const Color(0xff71cafa),
              ],
            ).createShader(p.getBounds()),
        );
        c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..color = Colors.white,
        );
      }
      if (showStars) {
        _star(c, Offset(16, flip ? 49 : 42), 9, const Color(0xffffd14b));
        _star(c, Offset(27, flip ? 32 : 124), 5, Colors.white);
        if (radiant) {
          _star(c, const Offset(132, 117), 10, const Color(0xffffe344));
        }
      }
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Evolution oldDelegate) =>
      oldDelegate.stage != stage || oldDelegate.showStars != showStars;
}
