import 'package:flutter/material.dart';
import 'package:smiley_toothy/custom_widgets/porcelain_tooth.dart';

/// A fixed coordinate system keeps the handle in the mascot's hand at any size.
class ToothShopIcon extends StatelessWidget {
  const ToothShopIcon({super.key});

  @override
  Widget build(BuildContext context) => FittedBox(
    child: SizedBox(
      width: 100,
      height: 80,
      child: CustomPaint(
        foregroundPainter: const _ShoppingBag(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -10,
              top: -1,
              width: 88,
              child: Transform.rotate(
                angle: -.09,
                child: PorcelainTooth.asset(
                  'assets/image/normal.png',
                  height: 88 * 624 / 720,
                ),
              ),
            ),
            const Positioned(
              left: 66,
              top: 5,
              child: Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xffffea8b),
                size: 16,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ShoppingBag extends CustomPainter {
  const _ShoppingBag();

  @override
  void paint(Canvas canvas, Size size) {
    // The arm curves up to the grip, leaving the tooth's smile visible.
    final enamel =
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xffb7e5fc), Color(0xff6fa4d4)],
          ).createShader(const Rect.fromLTWH(50, 34, 28, 13));
    canvas.drawPath(
      Path()
        ..moveTo(54, 39)
        ..quadraticBezierTo(65, 47, 75, 32),
      enamel
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 9,
    );

    canvas.save();
    canvas.translate(75, 32);
    canvas.rotate(-.11);
    final bag =
        Path()
          ..moveTo(-14, 13)
          ..lineTo(13, 13)
          ..quadraticBezierTo(16, 13, 16, 16)
          ..lineTo(19, 38)
          ..quadraticBezierTo(19, 42, 15, 42)
          ..lineTo(-16, 42)
          ..quadraticBezierTo(-20, 42, -19, 38)
          ..lineTo(-17, 16)
          ..quadraticBezierTo(-17, 13, -14, 13)
          ..close();
    canvas.drawShadow(bag, const Color(0x990b1451), 3, false);
    canvas.drawPath(
      bag,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xfffff4a2), Color(0xffffc339), Color(0xffff8518)],
        ).createShader(const Rect.fromLTWH(-19, 13, 38, 29)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(11, 13)
        ..lineTo(14, 42)
        ..lineTo(18, 40)
        ..lineTo(15, 14)
        ..close(),
      Paint()..color = const Color(0x99e57913),
    );
    final handle =
        Path()
          ..moveTo(-10, 17)
          ..cubicTo(-10, -5, 7, -5, 7, 17);
    final line =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      handle,
      line
        ..strokeWidth = 4
        ..color = const Color(0xffbc591e),
    );
    canvas.drawPath(
      handle,
      line
        ..strokeWidth = 2
        ..color = const Color(0xffffec95),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-2, 36)
        ..cubicTo(-19, 26, -7, 18, -2, 24)
        ..cubicTo(4, 18, 15, 26, -2, 36)
        ..close(),
      Paint()..color = const Color(0xffed3862),
    );
    canvas.drawOval(
      const Rect.fromLTWH(-9, -5, 15, 12),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.25, -.45),
          radius: .8,
          colors: [Colors.white, Color(0xffdef5ff), Color(0xff89c2e6)],
        ).createShader(const Rect.fromLTWH(-9, -5, 15, 12)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShoppingBag oldDelegate) => false;
}
