import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The home tour targets the inner circle. The painted rim stays behind Toothy.
class ToothWaterBubble extends StatelessWidget {
  const ToothWaterBubble({
    super.key,
    required this.diameter,
    required this.innerDiameter,
    required this.tint,
    this.targetKey,
  });

  final double diameter, innerDiameter;
  final Color tint;
  final Key? targetKey;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: tint),
      duration:
          MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 350),
      child: Center(
        child: SizedBox.square(key: targetKey, dimension: innerDiameter),
      ),
      builder:
          (_, color, child) => SizedBox.square(
            dimension: diameter,
            child: CustomPaint(
              painter: _WaterPainter(color ?? tint, innerDiameter / diameter),
              child: child,
            ),
          ),
    ),
  );
}

class _WaterPainter extends CustomPainter {
  const _WaterPainter(this.tint, this.innerRatio);
  final Color tint;
  final double innerRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final bounds = Offset.zero & size;
    final inside = Rect.fromCircle(center: center, radius: radius * innerRatio);
    final paint = Paint();

    // Keep a translucent band between the pale centre and the thin water line.
    paint.shader = RadialGradient(
      colors: [
        tint.withValues(alpha: .24),
        tint.withValues(alpha: .30),
        tint.withValues(alpha: .06),
        tint.withValues(alpha: .24),
      ],
      stops: [0, innerRatio, .94, 1],
    ).createShader(bounds);
    canvas.drawOval(bounds, paint);
    paint.shader = RadialGradient(
      center: const Alignment(-.25, -.32),
      radius: .72,
      colors: [
        Colors.white.withValues(alpha: .62),
        tint.withValues(alpha: .56),
        tint.withValues(alpha: .34),
      ],
      stops: const [0, .63, 1],
    ).createShader(inside);
    canvas.drawOval(inside, paint);

    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * .025
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, tint, tint.withValues(alpha: .64), Colors.white],
        stops: const [0, .26, .68, 1],
      ).createShader(bounds);
    canvas.drawOval(bounds.deflate(paint.strokeWidth / 2), paint);

    // Fade the reflections along the clear band, away from Toothy's face.
    void reflection(double angle, double length, double width, Color color) {
      final clear = color.withValues(alpha: 0);
      paint
        ..strokeCap = StrokeCap.round
        ..strokeWidth = radius * width
        ..shader = SweepGradient(
          endAngle: length,
          colors: [clear, color, clear],
          transform: GradientRotation(angle),
        ).createShader(bounds);
      canvas.drawArc(bounds.deflate(radius * .10), angle, length, false, paint);
    }

    reflection(math.pi * 1.14, .74, .048, Colors.white70);
    reflection(.38, .76, .035, Colors.white38);
  }

  @override
  bool shouldRepaint(_WaterPainter oldDelegate) =>
      oldDelegate.tint != tint || oldDelegate.innerRatio != innerRatio;
}
