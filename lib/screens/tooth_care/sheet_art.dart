import 'package:flutter/material.dart';
import '../../service/tooth_rewards.dart';

extension SheetArt on BedSheet {
  List<Color> get fabric => switch (this) {
    BedSheet.original => const [
      Color(0xff419ee5),
      Color(0xff66caff),
      Color(0xff697bf1),
      Color(0xff433aa8),
    ],
    BedSheet.car => const [
      Color(0xff1296a7),
      Color(0xff5be6da),
      Color(0xff12b9bd),
      Color(0xff116689),
    ],
    BedSheet.rocket => const [
      Color(0xff5843aa),
      Color(0xff9974fd),
      Color(0xff6047d2),
      Color(0xff382780),
    ],
    BedSheet.bunny => const [
      Color(0xffe76894),
      Color(0xffffacce),
      Color(0xfff770a3),
      Color(0xffb13876),
    ],
  };

  void drawPatch(Canvas c) {
    switch (this) {
      case BedSheet.car:
        _car(c);
      case BedSheet.rocket:
        _rocket(c);
      case BedSheet.bunny:
        _bunny(c);
      case BedSheet.original:
        break;
    }
  }
}

Paint _ink(int color) => Paint()..color = Color(color);

void _patch(Canvas c, Path path, int top, int bottom) {
  c.drawShadow(path, const Color(0xff30125e), 4, false);
  c.drawPath(
    path,
    _ink(0xfffff7dc)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 5,
  );
  c.drawPath(
    path,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(top), Color(bottom)],
      ).createShader(path.getBounds()),
  );
}

void _car(Canvas c) {
  final body =
      Path()
        ..moveTo(-34, 9)
        ..lineTo(-34, -2)
        ..quadraticBezierTo(-34, -8, -24, -8)
        ..lineTo(-17, -17)
        ..quadraticBezierTo(-15, -21, -7, -21)
        ..lineTo(4, -21)
        ..quadraticBezierTo(11, -21, 20, -8)
        ..quadraticBezierTo(35, -7, 35, 3)
        ..lineTo(35, 9)
        ..quadraticBezierTo(34, 14, 27, 14)
        ..lineTo(-28, 14)
        ..quadraticBezierTo(-34, 14, -34, 9)
        ..close();
  _patch(c, body, 0xffff9753, 0xffed1343);
  final glass =
      Path()
        ..moveTo(-18, -7)
        ..lineTo(-12, -16)
        ..lineTo(4, -16)
        ..lineTo(14, -7)
        ..close();
  c.drawPath(glass, _ink(0xffc9f6ff));
  c.drawRect(const Rect.fromLTWH(-5, -17, 3, 11), _ink(0xffed3344));
  c.drawRect(const Rect.fromLTWH(-32, 3, 64, 3), _ink(0xffffd049));
  c.drawCircle(const Offset(29, 0), 4, _ink(0xfffff5ad));
  for (final x in [-21.0, 21.0]) {
    final wheel = Offset(x, 13);
    c.drawCircle(wheel, 11, _ink(0xfffff7dc));
    c.drawCircle(wheel, 9, _ink(0xff27214d));
    c.drawCircle(wheel, 4, _ink(0xffd0e5fc));
  }
}

void _rocket(Canvas c) {
  c.rotate(.63);
  final flame =
      Path()
        ..moveTo(-7, 14)
        ..quadraticBezierTo(-10, 25, 0, 32)
        ..quadraticBezierTo(10, 25, 7, 14)
        ..close();
  c.drawPath(flame, _ink(0xffff8b39));
  c.drawCircle(const Offset(0, 21), 5, _ink(0xffffef81));
  final hull =
      Path()
        ..moveTo(0, -29)
        ..quadraticBezierTo(15, -19, 13, 2)
        ..quadraticBezierTo(23, 8, 21, 22)
        ..lineTo(9, 15)
        ..lineTo(-9, 15)
        ..lineTo(-21, 22)
        ..quadraticBezierTo(-23, 8, -13, 2)
        ..quadraticBezierTo(-15, -19, 0, -29)
        ..close();
  _patch(c, hull, 0xffff8f61, 0xffec295d);
  c.drawPath(
    Path()
      ..moveTo(-11, -13)
      ..quadraticBezierTo(-16, -1, -9, 15)
      ..lineTo(9, 15)
      ..quadraticBezierTo(16, -1, 11, -13)
      ..close(),
    _ink(0xfff3faff),
  );
  c.drawCircle(const Offset(0, -2), 9, _ink(0xff423585));
  c.drawCircle(const Offset(0, -2), 6, _ink(0xff38d6ff));
  c.drawCircle(const Offset(-2, -4), 2, _ink(0xffffffff));
}

void _bunny(Canvas c) {
  for (final x in [-11.0, 11.0]) {
    c.save();
    c.translate(x, -12);
    c.rotate(x * .022);
    c.drawOval(const Rect.fromLTWH(-8, -16, 16, 31), _ink(0xfffffdf5));
    c.drawOval(const Rect.fromLTWH(-4, -12, 8, 23), _ink(0xffff95b2));
    c.restore();
  }
  final head = Path()..addOval(const Rect.fromLTWH(-24, -10, 48, 34));
  _patch(c, head, 0xffffffff, 0xffffebda);
  for (final side in [-1.0, 1.0]) {
    c.drawCircle(Offset(10 * side, 6), 3.3, _ink(0xff432452));
    c.drawCircle(Offset(16 * side, 12), 4, _ink(0xffffa0ad));
  }
  c.drawPath(
    Path()
      ..moveTo(-4, 11)
      ..quadraticBezierTo(0, 17, 4, 11),
    _ink(0xff642d57)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );
}
