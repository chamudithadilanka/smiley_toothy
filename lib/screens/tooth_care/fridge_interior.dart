part of 'food_corner.dart';

class _FridgeCavity extends CustomPainter {
  const _FridgeCavity();
  @override
  bool shouldRepaint(_FridgeCavity oldDelegate) => false;

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    c.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xff569bb0),
            Color(0xffbce5f5),
            Color(0xffd3f4fd),
            Color(0xff6db1cf),
          ],
          stops: [0, .08, .82, 1],
        ).createShader(Offset.zero & size),
    );
    final back = Rect.fromLTRB(16, 17, w - 16, h - 13);
    c.drawRRect(
      RRect.fromRectAndRadius(back, const Radius.circular(13)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffeaffff), Color(0xffc4eaf9), Color(0xffaedcea)],
        ).createShader(back),
    );
    for (final x in [0.0, w]) {
      c.save();
      c.translate(x, 0);
      if (x > 0) c.scale(-1, 1);
      final wall =
          Path()
            ..moveTo(0, 0)
            ..lineTo(17, 18)
            ..lineTo(17, h - 16)
            ..lineTo(0, h)
            ..close();
      c.drawPath(
        wall,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xff83c5df), Color(0xffdeffff), Color(0xffabd9ec)],
          ).createShader(wall.getBounds()),
      );
      c.restore();
    }
    final lamp = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w / 2, 11), width: w * .43, height: 8),
      const Radius.circular(6),
    );
    c.drawRRect(
      lamp.inflate(5),
      Paint()
        ..color = const Color(0xffedffff)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    c.drawRRect(lamp, Paint()..color = Colors.white);
    for (final i in [-1, 1]) {
      for (int j = 0; j < 4; j++) {
        final x = w / 2 + i * (w * .28 + j * 6);
        c.drawLine(
          Offset(x, 9),
          Offset(x, 13),
          Paint()
            ..color = const Color(0xff46879d)
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    c.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(1.5),
        const Radius.circular(21),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white70,
    );
  }
}

class _GlassShelf extends CustomPainter {
  const _GlassShelf();
  @override
  bool shouldRepaint(_GlassShelf oldDelegate) => false;
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final tray =
        Path()
          ..moveTo(16, h - 29)
          ..lineTo(w - 16, h - 29)
          ..lineTo(w - 2, h - 9)
          ..lineTo(2, h - 9)
          ..close();
    c.drawPath(
      tray,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff95c9df), Color(0xffe7ffff), Color(0xffa0def0)],
        ).createShader(tray.getBounds()),
    );
    for (int i = 0; i < 3; i++) {
      c.drawOval(
        Rect.fromCenter(
          center: Offset(w * (i + .5) / 3, h - 17),
          width: w * .23,
          height: 10,
        ),
        Paint()
          ..color = const Color(0x46205786)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    final lip = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, h - 11, w - 2, 11),
      const Radius.circular(4),
    );
    c.drawShadow(Path()..addRRect(lip), const Color(0xff347d9a), 4, false);
    c.drawRRect(
      lip,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xffeaffff), Color(0xff71c5df)],
          stops: [0, .35, 1],
        ).createShader(lip.outerRect),
    );
  }
}

/// Inside of the swinging door, including the clear rails and little bottles.
/// The hinge is at x=0 and the door face is viewed from the back.
class _DoorLiner extends CustomPainter {
  const _DoorLiner();
  @override
  bool shouldRepaint(_DoorLiner oldDelegate) => false;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 100, size.height / 200);
    void box(
      double x,
      double y,
      double w,
      double h,
      double r,
      List<Color> colors,
    ) {
      final rect = Rect.fromLTWH(x, y, w, h);
      c.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(r)),
        Paint()..shader = LinearGradient(colors: colors).createShader(rect),
      );
    }

    box(0, 1, 99, 198, 9, const [
      Color(0xff219797),
      Color(0xff61dcce),
      Color(0xffaaffe9),
      Color(0xff2ca4a5),
    ]);
    box(5, 6, 87, 188, 8, const [
      Color(0xff6dabc4),
      Color(0xffd7fbff),
      Color(0xffa9d7e5),
    ]);
    for (final y in [56.0, 119.0, 181.0]) {
      for (int i = 0; i < 2; i++) {
        final x = 18.0 + i * 34;
        final color =
            y < 70
                ? const Color(0xffffc15d)
                : y < 150
                ? const Color(0xff70dab8)
                : const Color(0xffff8ea6);
        box(x + 3, y - 32, 22, 27, 5, [color, Colors.white, color]);
        box(x + 8, y - 36, 12, 7, 2, [color, color]);
        box(x + 3, y - 23, 22, 10, 2, [Colors.white, color, Colors.white]);
      }
      box(9, y - 13, 80, 19, 5, const [
        Color(0xff77ccdf),
        Color(0xc4ffffff),
        Color(0xff99deec),
      ]);
      box(9, y - 14, 80, 3, 1, const [Color(0xffe9ffff), Colors.white]);
    }
  }
}
