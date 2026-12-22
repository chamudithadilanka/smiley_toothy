import 'dart:math' as math;

import 'package:flutter/material.dart';

class StreakFlame extends CustomPainter {
  StreakFlame(this.clock) : super(repaint: clock);
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 56);
    final phase = clock.value * 12 * math.pi;
    final sway = 2.6 * math.sin(phase);
    final rise = 1.8 * math.cos(phase);
    final outer =
        Path()
          ..moveTo(22 + sway, 3 + rise)
          ..cubicTo(36, 10, 36, 23, 36, 23)
          ..quadraticBezierTo(40, 20, 40, 15 + rise)
          ..cubicTo(56, 40, 39, 54, 24, 54)
          ..cubicTo(6, 54, -5, 37, 10, 18)
          ..quadraticBezierTo(10, 25, 14, 27)
          ..quadraticBezierTo(24, 15, 22 + sway, 3 + rise);
    const gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFEC70), Color(0xFFFF9B24), Color(0xFFFF5039)],
    );
    canvas.drawPath(
      outer,
      Paint()
        ..shader = gradient.createShader(const Rect.fromLTWH(0, 0, 48, 54)),
    );
    final inner =
        Path()
          ..moveTo(26 - sway, 25 - rise)
          ..cubicTo(28, 33, 36, 36, 34, 44)
          ..cubicTo(31, 55, 14, 53, 14, 42)
          ..quadraticBezierTo(14, 37, 26 - sway, 25 - rise);
    canvas.drawPath(inner, Paint()..color = const Color(0xFFFFF7A4));
  }

  @override
  bool shouldRepaint(StreakFlame oldDelegate) => clock != oldDelegate.clock;
}
