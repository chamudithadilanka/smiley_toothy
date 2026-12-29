part of 'room_art.dart';

/// The kitchen shares the bottom-aligned coordinates of the fridge and plate.
class _Kitchen {
  _Kitchen(this.c, this.accent);
  final Canvas c;
  final Color accent;
  static const _cream = 0xfffffbec;
  static const _wood = [0xffffdc9e, 0xffe9a66e];
  static const _mint = [0xffb9f5df, 0xff72d4c5];

  Paint _ink(int color) => Paint()..color = Color(color);
  Paint _shade(Rect rect, List<int> colors) =>
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors.map(Color.new).toList(),
        ).createShader(rect);

  void _box(
    double x,
    double y,
    double w,
    double h,
    double r,
    List<int> colors,
  ) {
    final rect = Rect.fromLTWH(x, y, w, h);
    c.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(r)),
      colors.length == 1 ? _ink(colors[0]) : _shade(rect, colors),
    );
  }

  void _line(
    double x,
    double y,
    double x2,
    double y2,
    double width,
    int color,
  ) {
    c.drawLine(
      Offset(x, y),
      Offset(x2, y2),
      _ink(color)
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  void paint(double left, double top, double width) {
    _box(left, top, width, 330 - top, 0, const [0xffffdbb6, 0xfffff4d6]);
    // Glazed tiles and the warm checkerboard floor continue on wide screens.
    for (double y = 66; y < 223; y += 29) {
      for (double x = left - 25; x < left + width; x += 50) {
        _box(x, y, 48, 27, 4, const [0xfffffdf1, 0xffffead3]);
      }
    }
    _box(left, 316, width, 154, 0, const [0xffe9ad85, 0xffffe8bb]);
    for (int row = 0; row < 4; row++) {
      final y = 316 + row * 40.0;
      for (int j = -(width / 100).ceil(); j <= (width / 100).ceil(); j++) {
        if ((j + row).isOdd) continue;
        final a = 55 + row * 13.0, b = a + 13;
        c.drawPath(
          Path()
            ..moveTo(200 + j * a, y)
            ..relativeLineTo(a, 0)
            ..lineTo(200 + (j + 1) * b, y + 40)
            ..relativeLineTo(-b, 0)
            ..close(),
          _ink(0x66fff8d8),
        );
      }
    }
    _counter(left, width);
    _window(top);
    _cupboards(top, left, width);
    _stove();
    c.drawOval(
      const Rect.fromLTWH(130, 334, 140, 13),
      _ink(0x388b4b40)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    _table();
  }

  void _counter(double left, double width) {
    _box(left, 226, width, 100, 0, const [0xff629a96, 0xff508f88]);
    for (
      double x = 6 - 96 * ((6 - left) / 96).ceilToDouble();
      x < 290;
      x += 96
    ) {
      _box(x, 225, 94, 93, 5, _mint);
      _box(x + 7, 236, 80, 76, 5, const [0xff64bcb0, 0xffdcffeb]);
      _box(x + 10, 239, 74, 70, 4, _mint);
      _line(x + 36, 249, x + 58, 249, 7, 0xff4da699);
      _line(x + 36, 247, x + 58, 247, 6, _cream);
    }
    _box(left, 228, width, 15, 0, const [0x49353e53, 0x00353e53]);
    _box(left, 210, width, 21, 4, const [0xfffff2d8, 0xffffce91, 0xffcf8757]);
    _box(left, 210, width, 11, 3, const [0xfffff0ce]);
    for (double x = 305; x < 400 - left; x += 96) {
      _box(x, 229, 90, 87, 7, _mint);
      for (final y in [237.0, 276.0]) {
        _box(x + 6, y, 78, 32, 5, const [0xffe3fff3, 0xff9ce4d4]);
        _line(x + 35, y + 14, x + 55, y + 14, 6, 0xff5bb2a7);
      }
    }
    c.drawOval(const Rect.fromLTWH(303, 316, 96, 17), _ink(0x388f5442));
  }

  void _window(double top) {
    final y = top + 10;
    _box(99, y, 202, 184 - y, 15, const [0x27ab6546]);
    _box(99, y - 4, 202, 181 - y, 15, const [_cream]);
    _box(106, y, 188, 170 - y, 11, const [0xff92b9b7]);
    final view = RRect.fromRectAndRadius(
      Rect.fromLTRB(109, y + 4, 291, 168),
      const Radius.circular(9),
    );
    c.save();
    c.clipRRect(view);
    c.drawRect(
      view.outerRect,
      _shade(view.outerRect, const [0xff64ceff, 0xffc3f6ff, 0xfffffcd0]),
    );
    // Keep the sun below the toolbar as the window grows on tall screens.
    final skyY = y * .35;
    final sun = Offset(250, skyY + 50);
    c.drawCircle(sun, 31, _ink(0x55fff8a0));
    c.drawCircle(sun, 22, _ink(0xffffdf64));
    for (final p in [Offset(143, skyY + 62), Offset(283, skyY + 103)]) {
      for (int j = -1; j <= 1; j++) {
        c.drawCircle(
          p + Offset(j * 17.0, j == 0 ? -6 : 0),
          j == 0 ? 18 : 12,
          _ink(0xfff6feff),
        );
      }
    }
    for (int i = 0; i < 4; i++) {
      final hill = Rect.fromLTWH(60 + i * 58.0, 105 + (i % 2) * 16.0, 144, 104);
      c.drawOval(hill, _shade(hill, const [0xffa6ed99, 0xff39c896]));
    }
    _line(200, y, 200, 174, 6, _cream);
    _line(100, 88, 300, 88, 6, _cream);
    c.restore();
    _box(92, 168, 216, 14, 6, const [0xfffffdf1, 0xffffd8a6]);
    // A scalloped gingham curtain.
    final trim = Color.lerp(const Color(0xffff8871), accent, .24)!.toARGB32();
    for (int i = 0; i < 8; i++) {
      final x = 96 + i * 26.0;
      _box(x, top - 16, 26, 60, 12, const [0x308f5942]);
      _box(
        x,
        top - 20,
        26,
        60,
        12,
        i.isEven ? [0xffffbea3, trim] : const [0xfffffdf3, 0xffffe7d0],
      );
    }
    _line(98, top + 18, 302, top + 18, 8, 0x44ffffff);
  }

  void _cupboards(double top, double left, double width) {
    for (final right in [false, true]) {
      final x = right ? 305.0 : left;
      final w = (width - 210) / 2;
      _box(x, top, w, 83 - top, 3, const [0x30a45f4f, 0x00a45f4f]);
      _box(x, top - 5, w, 73 - top, 6, const [0xff88daca, 0xff3fa79d]);
      for (double d = 0; d < w; d += 91) {
        final dx = right ? x + 3 + d : 92 - 88 - d;
        _box(dx, top - 6, 88, 69 - top, 6, _mint);
        _box(dx + 7, top + 3, 74, 52 - top, 6, const [0xff75cabb, 0xffd7ffed]);
        _box(dx + 10, top + 6, 68, 46 - top, 4, _mint);
        if (top < -120) {
          _box(dx, -75, 88, 134, 6, _mint);
          _box(dx + 7, -68, 74, 120, 6, const [0xff75cabb, 0xffd7ffed]);
          _box(dx + 10, -65, 68, 114, 4, _mint);
          _line(dx, -76, dx + 88, -76, 3, 0xff59bfb0);
        }
        final knob = Offset(dx + (right ? 18 : 70), 40);
        c.drawCircle(knob + const Offset(0, 2), 6, _ink(0xff4daf9f));
        c.drawCircle(knob, 5.5, _ink(0xfffffbeb));
        c.drawCircle(knob, 3, _ink(0xffffb54e));
      }
      _box(x, 61, w, 10, 4, _wood);
    }
    // Two little pantry jars and a herb pot just above the fridge.
    _box(302, 121, 110, 12, 5, const [0x40a96149, 0x00a96149]);
    _box(299, 116, 109, 10, 4, _wood);
    for (int i = 0; i < 2; i++) {
      final x = 306 + i * 27.0;
      final y = 87 + i * 6.0;
      _box(x, y, 23, 116 - y, 6, const [0xfffbffff, 0xffc6e5ed]);
      _box(x + 2, y + 6, 19, 108 - y, 5, [i == 0 ? 0xffffb764 : 0xffff8792]);
      _box(x - 1, y - 4, 25, 7, 3, _wood);
      _line(x + 5, y + 5, x + 5, y + 14, 3, 0x99ffffff);
      _box(x + 7, y + 9, 10, 7, 2, const [_cream]);
    }
    for (int i = -2; i <= 2; i++) {
      c.save();
      c.translate(377, 102);
      c.rotate(i * .58);
      c.drawOval(
        const Rect.fromLTWH(-5, -24, 10, 25),
        _ink(i.isEven ? 0xff40be83 : 0xff8bda69),
      );
      c.restore();
    }
    _box(364, 97, 26, 19, 6, const [0xffffb68b, 0xffed775c]);
    _box(362, 96, 30, 6, 3, const [0xffffcf99]);
  }

  void _stove() {
    // Hanging utensils.
    _line(0, 87, 86, 87, 6, 0xffab8b80);
    for (int i = 0; i < 3; i++) {
      final x = 15.0 + 28 * i;
      _line(x, 88, x, 119, 5, 0xff7796aa);
      _line(x, 94, x, 109, 7, [0xffef956e, 0xff62c4bc, 0xffe9ad59][i]);
      if (i == 1) {
        _box(x - 9, 114, 18, 19, 4, const [0xffaac3c9, 0xff6d909c]);
        for (int k = -1; k <= 1; k++) {
          _line(x + 4 * k, 118, x + 4 * k, 128, 2, 0xffffedd8);
        }
      } else {
        c.drawOval(
          Rect.fromCenter(center: Offset(x, 123), width: 17, height: 21),
          _ink(0xff83a5b4),
        );
        c.drawOval(
          Rect.fromCenter(center: Offset(x - 2, 121), width: 10, height: 15),
          _ink(0xffb4d2d9),
        );
      }
    }
    // Enamel oven and cooktop.
    _box(0, 225, 102, 96, 7, const [0xffebe0d2, 0xfffff9ee]);
    _box(6, 249, 90, 65, 8, const [0xff7091a3, 0xff445773]);
    _box(13, 264, 76, 43, 6, const [0xff344867, 0xff677ca2]);
    _line(16, 259, 86, 259, 6, 0xff243958);
    _line(15, 256, 87, 256, 7, _cream);
    _line(22, 300, 47, 271, 6, 0x31ffffff);
    _line(32, 300, 57, 271, 3, 0x31ffffff);
    for (final x in [17.0, 37.0, 82.0]) {
      c.drawCircle(Offset(x, 237), 7, _ink(0xff7f9ca9));
      c.drawCircle(Offset(x, 236), 5.5, _ink(0xffffb666));
      _line(x, 232, x, 235, 2, _cream);
    }
    _box(50, 233, 18, 8, 3, const [0xff54778a]);
    _box(3, 209, 96, 10, 4, const [0xff728d9d, 0xff43536d]);
    _line(13, 206, 86, 206, 7, 0xff42546c);
    // A glossy red soup pot.
    _line(10, 183, 90, 183, 9, 0xff844d55);
    _box(19, 172, 62, 34, 13, const [0xffef5c50, 0xffff9781, 0xffe44b50]);
    _line(26, 181, 26, 191, 4, 0x88ffffff);
    _box(42, 151, 16, 12, 6, const [0xff966167, 0xff6f4753]);
    c.drawOval(
      const Rect.fromLTWH(20, 158, 60, 26),
      _shade(const Rect.fromLTWH(20, 158, 60, 17), const [
        0xffffb07e,
        0xffed5049,
      ]),
    );
    _box(15, 170, 70, 6, 3, const [0xfffff4cf, 0xffd3c9bd]);
    _line(32, 164, 40, 162, 3, 0xafffffff);
    for (final x in [40.0, 60.0]) {
      c.drawCircle(Offset(x, 186), 2.4, _ink(0xff683a4f));
    }
    c.drawArc(
      const Rect.fromLTWH(46, 185, 8, 6),
      0,
      math.pi,
      false,
      _ink(0xff683a4f)
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke,
    );
  }

  void _table() {
    const table = Rect.fromLTWH(7, 350, 386, 123);
    c.drawOval(table.shift(const Offset(0, 11)), _ink(0xffab6149));
    c.drawOval(table, _shade(table, const [0xffffecc6, 0xfff8ac65]));
    const plate = Rect.fromLTWH(21, 353, 358, 108);
    c.drawOval(plate.shift(const Offset(0, 6)), _ink(0x45a05f55));
    c.drawOval(plate, _shade(plate, const [0xffffffff, 0xfffff4e6]));
    c.drawOval(
      plate.deflate(7),
      _ink(0xff9ae3d7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    c.drawOval(
      plate.deflate(15),
      _shade(plate, const [0xffffe2d3, 0xfffff1e6]),
    );
  }
}

/// Only repaint the little wisps above the pot, using the room's idle clock.
class KitchenSteam extends CustomPainter {
  KitchenSteam(this.clock) : super(repaint: clock);
  final Animation<double> clock;

  @override
  void paint(Canvas c, Size size) {
    final paint =
        Paint()
          ..strokeWidth = 3.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final t = (clock.value * 2 + i / 3) % 1;
      final x = 8 + 16.0 * i + 2 * math.sin(t * math.pi * 2);
      final y = size.height - 17 * t;
      paint.color = Colors.white.withValues(alpha: .9 * math.sin(t * math.pi));
      c.drawPath(
        Path()
          ..moveTo(x, y)
          ..cubicTo(x - 10, y - 7, x + 9, y - 11, x, y - 19),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(KitchenSteam oldDelegate) => clock != oldDelegate.clock;
}
