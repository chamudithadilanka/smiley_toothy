part of 'tooth_outfit.dart';

Paint _stroke(Color color, double width) =>
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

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

  const mint = [Color(0xffaeffee), Color(0xff33dbc8), Color(0xff05788a)];
  const peach = [Color(0xfffff7ed), Color(0xffffccba), Color(0xffdd7380)];
  const pink = [Color(0xffffd2de), Color(0xffff72a0), Color(0xffbc2f6b)];
  const ink = [Color(0xff526189), Color(0xff222647), Color(0xff111630)];
  const frost = [Colors.white, Color(0xfff4faff), Color(0xff89b7dc)];
  void oval(double x, double y, double w, double h, List<Color> colors) {
    shape(
      Path()
        ..addOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h)),
      colors,
    );
  }

  void pair(void Function() draw) {
    for (final side in [-1.0, 1.0]) {
      c.save();
      c.scale(side, 1);
      draw();
      c.restore();
    }
  }

  void band(List<Color> colors) {
    shape(
      Path()
        ..moveTo(-44, 13)
        ..cubicTo(-37, -22, 37, -22, 44, 13)
        ..quadraticBezierTo(40, 17, 37, 12)
        ..cubicTo(23, -5, -23, -5, -37, 12)
        ..quadraticBezierTo(-40, 17, -44, 13)
        ..close(),
      colors,
    );
  }

  switch (hat) {
    case Headwear.kitten:
      pair(() {
        shape(
          Path()
            ..moveTo(11, -7)
            ..quadraticBezierTo(23, -30, 39, -33)
            ..cubicTo(46, -33, 47, -5, 39, 9)
            ..close(),
          mint,
        );
        shape(
          Path()
            ..moveTo(20, -7)
            ..quadraticBezierTo(30, -24, 37, -25)
            ..quadraticBezierTo(40, -10, 35, 1)
            ..close(),
          pink,
        );
      });
      band(mint);
      gem(0, -8, 6, const Color(0xffffbe39));
      c.drawCircle(
        const Offset(0, -6),
        1.6,
        Paint()..color = const Color(0xffa8560a),
      );
    case Headwear.berry:
      const berry = [Color(0xffff98a3), Color(0xffff405c), Color(0xffad1445)];
      shape(
        Path()
          ..moveTo(-38, 4)
          ..cubicTo(-38, -46, 38, -46, 38, 4)
          ..quadraticBezierTo(0, -6, -38, 4)
          ..close(),
        berry,
      );
      for (final p in const [
        Offset(-24, -11),
        Offset(-11, -20),
        Offset(0, -10),
        Offset(11, -20),
        Offset(24, -11),
      ]) {
        c.drawOval(
          Rect.fromCenter(center: p, width: 3.4, height: 6),
          Paint()..color = const Color(0xffffedaa),
        );
      }
      for (final angle in [-1.04, 0.0, 1.04]) {
        c.save();
        c.translate(0, -29);
        c.rotate(angle);
        oval(0, -7, 9, 16, mint);
        c.restore();
      }
      shape(
        Path()
          ..moveTo(-41, 0)
          ..quadraticBezierTo(0, -13, 41, 0)
          ..quadraticBezierTo(46, 6, 40, 11)
          ..quadraticBezierTo(0, 0, -40, 11)
          ..quadraticBezierTo(-46, 6, -41, 0)
          ..close(),
        pink,
      );
    case Headwear.panda:
      pair(() {
        oval(30, -26, 25, 25, ink);
        oval(30, -26, 13, 13, pink);
      });
      shape(
        Path()
          ..moveTo(-40, 9)
          ..cubicTo(-43, -47, 43, -47, 40, 9)
          ..quadraticBezierTo(0, 2, -40, 9)
          ..close(),
        frost,
      );
      pair(() {
        c.translate(15, -11);
        c.rotate(-.45);
        oval(0, 0, 13, 17, ink);
        gem(-1, -1, 3.4, const Color(0xff12132a));
        oval(10, 1, 7, 4, pink);
      });
      oval(0, -5, 8, 5, ink);
      c.drawPath(
        Path()
          ..moveTo(-5, -2)
          ..quadraticBezierTo(0, 3, 5, -2),
        _stroke(const Color(0xff29335a), 1.6),
      );
    case Headwear.headphones:
      final arc =
          Path()
            ..moveTo(-48, 28)
            ..cubicTo(-50, -28, 50, -28, 48, 28);
      c.drawPath(arc, _stroke(const Color(0xff33216d), 10));
      c.drawPath(arc, _stroke(const Color(0xffa37bff), 6));
      c.drawPath(arc, _stroke(const Color(0xff6dfff9), 2));
      pair(() {
        c.translate(48, 30);
        c.rotate(-.12);
        oval(-3, 0, 16, 34, ink);
        oval(2, 0, 17, 30, violet);
        oval(4, 0, 10, 19, mint);
        c.drawPath(
          Path()
            ..moveTo(5, -5)
            ..lineTo(2, 0)
            ..lineTo(6, 0)
            ..lineTo(3, 5),
          _stroke(Colors.white, 1.8),
        );
      });
    case Headwear.bunny:
      pair(() {
        c.translate(18, -4);
        c.rotate(.29);
        oval(0, -22, 21, 49, peach);
        oval(0, -23, 10, 34, pink);
      });
      band(peach);
      pair(() => oval(7, -7, 14, 11, pink));
      gem(0, -7, 5, const Color(0xffffc345));
    case Headwear.pirate:
      shape(
        Path()
          ..moveTo(-37, 7)
          ..lineTo(-46, -19)
          ..quadraticBezierTo(-45, -25, -28, -20)
          ..cubicTo(-15, -48, 15, -48, 28, -20)
          ..quadraticBezierTo(45, -25, 46, -19)
          ..lineTo(37, 7)
          ..quadraticBezierTo(0, -2, -37, 7)
          ..close(),
        ink,
      );
      c.drawPath(
        Path()
          ..moveTo(-42, -16)
          ..lineTo(-35, 4)
          ..quadraticBezierTo(0, -6, 35, 4)
          ..lineTo(42, -16),
        _stroke(const Color(0xffffc653), 4),
      );
      oval(0, -19, 21, 21, gold);
      oval(0, -19, 16, 16, ink);
      final anchor = _stroke(Colors.white, 1.8);
      c.drawCircle(const Offset(0, -23), 1.8, anchor);
      c.drawPath(
        Path()
          ..moveTo(0, -21)
          ..lineTo(0, -14)
          ..moveTo(-5, -18)
          ..quadraticBezierTo(0, -10, 5, -18)
          ..moveTo(-3, -20)
          ..lineTo(3, -20),
        anchor,
      );
    case Headwear.dragon:
      pair(() {
        shape(
          Path()
            ..moveTo(18, -15)
            ..quadraticBezierTo(39, -23, 39, -45)
            ..quadraticBezierTo(54, -18, 30, -4)
            ..close(),
          gold,
        );
        shape(
          Path()
            ..moveTo(21, -11)
            ..lineTo(50, -19)
            ..lineTo(43, -6)
            ..lineTo(50, -7)
            ..lineTo(30, 8)
            ..close(),
          mint,
        );
      });
      shape(
        Path()
          ..moveTo(-39, 9)
          ..cubicTo(-37, -39, 37, -39, 39, 9)
          ..quadraticBezierTo(0, -1, -39, 9)
          ..close(),
        mint,
      );
      pair(() {
        oval(19, -11, 14, 14, gold);
        oval(19, -11, 6, 10, ink);
        gem(17, -14, 1.5, Colors.white);
      });
      shape(
        Path()
          ..moveTo(0, -37)
          ..lineTo(7, -22)
          ..lineTo(0, -14)
          ..lineTo(-7, -22)
          ..close(),
        gold,
      );
      oval(0, -2, 27, 14, mint);
      pair(() => oval(6, -2, 3, 4, ink));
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
