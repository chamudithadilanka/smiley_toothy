import 'package:flutter/material.dart';
import 'package:smiley_toothy/custom_widgets/porcelain_tooth.dart';

/// The tooth and its shopping bag share a baseline on the 100 × 80 canvas.
class ToothShopIcon extends StatelessWidget {
  const ToothShopIcon({super.key});

  @override
  Widget build(BuildContext context) => FittedBox(
    child: SizedBox(
      width: 100,
      height: 80,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 5,
            top: 2,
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
            left: 66.5,
            top: 7,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: Color(0xffffea8b),
              size: 16,
            ),
          ),
          const Positioned(left: 53, top: 29, child: ShopBagIcon(size: 44)),
        ],
      ),
    ),
  );
}

/// The same gold bag appears beside Toothy and on the wardrobe shortcut.
class ShopBagIcon extends StatelessWidget {
  const ShopBagIcon({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _ShoppingBag());
}

class _ShoppingBag extends CustomPainter {
  const _ShoppingBag();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.shortestSide / 44);
    canvas.translate(22, 1);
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
    canvas.drawPath(
      bag.shift(const Offset(0, 1.6)),
      Paint()
        ..color = const Color(0x660f123e)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    canvas.drawPath(
      bag,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xfffff8bb), Color(0xffffc339), Color(0xffff8617)],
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
          ..cubicTo(-10, -3, 7, -3, 7, 17);
    final line =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
    // Raised lip and a soft reflection along the lit edge.
    canvas.drawPath(
      Path()
        ..moveTo(-15.5, 27)
        ..lineTo(-14.5, 17)
        ..quadraticBezierTo(-14.5, 15, -12, 15)
        ..lineTo(10, 15),
      line
        ..strokeWidth = 2
        ..color = Colors.white60,
    );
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
    final heart =
        Path()
          ..moveTo(-2, 37)
          ..cubicTo(-20, 26, -8, 17, -2, 23)
          ..cubicTo(4, 17, 16, 26, -2, 37)
          ..close();
    canvas.drawPath(
      heart.shift(const Offset(0, 1.5)),
      Paint()..color = const Color(0xffc35a24),
    );
    canvas.drawPath(
      heart,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffff81a2), Color(0xfff43062), Color(0xffce164e)],
        ).createShader(const Rect.fromLTWH(-11, 22, 18, 14)),
    );
    canvas.drawOval(
      const Rect.fromLTWH(-8, 24, 3.5, 2),
      Paint()..color = Colors.white70,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShoppingBag oldDelegate) => false;
}
