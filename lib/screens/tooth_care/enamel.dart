import 'dart:math' as math;

import 'package:flutter/material.dart';

// Coordinates in the square containing the normal/sad tooth, away from its
// animated eyes, eyebrows and mouth. Shared by the painter and hit testing.
const spots = [
  Offset(.32, .64),
  Offset(.69, .53),
  Offset(.49, .27),
  Offset(.62, .74),
  Offset(.23, .41),
  Offset(.755, .355),
  Offset(.32, .76),
  Offset(.735, .28),
  Offset(.64, .61),
];

// A stroke cleans only the areas crossed by the bristles, even if the
// platform coalesces a long swipe into just a few pointer events.
void scrub(
  List<double> left,
  Offset from,
  Offset to, {
  void Function(int)? onBrush,
}) {
  final delta = to - from;
  final length = delta.distance;
  if (length == 0) return;
  final samples = (length / .015).ceil();
  for (var j = 0; j < samples; j++) {
    final point = from + delta * ((j + .5) / samples);
    for (var i = 0; i < spots.length; i++) {
      if (left[i] <= 0) continue;
      final diff = point - spots[i];
      if (Offset(diff.dx, diff.dy * 1.3).distance < .115) {
        final remaining = left[i] - length / samples / .21;
        left[i] = remaining < .06 ? 0 : remaining;
        onBrush?.call(i);
      }
    }
  }
}

class EnamelPainter extends CustomPainter {
  EnamelPainter(
    this.amount, {
    this.residue,
    this.rinse = 0,
    this.foamOnly = false,
    this.foamColors,
  });
  final bool foamOnly;
  final List<Color>? foamColors;
  final double amount;
  final List<double>? residue;
  final double rinse;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(side / 360);
    for (int i = 0; i < spots.length; i++) {
      final spot = spots[i] * 360;
      final left = residue?[i] ?? (amount * 1.65 - i * .09).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(spot.dx, spot.dy);
      if (residue != null && left < 1) {
        // The spray reaches higher spots first. Let each patch run down
        // the tooth and dissolve before the stream ends.
        final delay = spots[i].dy * .36;
        final washed = Curves.easeInOut.transform(
          ((rinse - delay) / .70).clamp(0.0, 1.0),
        );
        final foam = (1 - left) * (1 - washed);
        if (foam > 0) {
          canvas.save();
          canvas.translate(0, washed * 37);
          canvas.scale(math.sqrt(foam));
          _foam(canvas, i);
          canvas.restore();
        }
      }
      // A partially brushed spot must remain visible over the foam.
      if (!foamOnly && left > 0) {
        canvas.scale(residue == null ? math.sqrt(left) : .45 + .55 * left);
        _patch(canvas, i);
      }
      canvas.restore();
    }
    canvas.restore();
  }

  void _patch(Canvas c, int i) {
    final p = Paint();
    c.rotate(math.sin(i * 3.8) * .45);
    final r = i % 3 == 0 ? 16.0 : 12.0;
    final path = Path();
    for (int j = 0; j <= 44; j++) {
      final a = j * math.pi / 22;
      final radius =
          r * (1 + .13 * math.cos(5 * a + i) + .08 * math.sin(3 * a));
      final x = radius * math.cos(a) * 1.12;
      final y = radius * math.sin(a) * .82;
      if (j == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    c.drawPath(
      path.shift(const Offset(0, 2)),
      p..color = const Color(0x47886929),
    );
    c.drawPath(
      path,
      p
        ..color = const Color(0xdfffffff)
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.5),
          radius: .82,
          colors: [Color(0xffffee8a), Color(0xfff6c747), Color(0xffdea233)],
        ).createShader(path.getBounds()),
    );
    p.shader = null;
    p.color = const Color(0xffcb912f);
    c.drawCircle(Offset(r * .48, -r * .18), r * .16, p);
    c.drawCircle(Offset(-r * .24, r * .4), r * .1, p);
    c.drawCircle(
      Offset(r * 1.28, r * .5),
      3.2,
      p..color = const Color(0xffffcd49),
    );
    c.drawCircle(Offset(-r * 1.25, -r * .74), 2.4, p);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(-.43 * r, -.35 * r),
        width: r * .5,
        height: r * .22,
      ),
      p..color = const Color(0xbfffffe7),
    );
  }

  void _foam(Canvas c, int index) {
    for (int i = 0; i < 9; i++) {
      final angle = i * 2.4 + index;
      final point = Offset.fromDirection(angle, math.sqrt(i) * 7);
      bubble(c, point, 13 - i * .94, tint: foamColors?[index]);
    }
  }

  @override
  bool shouldRepaint(EnamelPainter old) =>
      amount != old.amount ||
      residue != null ||
      old.residue != null ||
      rinse != old.rinse;
}

void bubble(Canvas canvas, Offset center, double r, {Color? tint}) {
  final paint = Paint();
  canvas.drawCircle(
    center,
    r,
    paint
      ..shader = RadialGradient(
        center: const Alignment(-.28, -.5),
        radius: .84,
        colors:
            tint == null
                ? const [Colors.white, Color(0xe0e2faff), Color(0xb387d7ff)]
                : [Colors.white, Color.lerp(tint, Colors.white, .42)!, tint],
      ).createShader(Rect.fromCircle(center: center, radius: r)),
  );
  paint.shader = null;
  canvas.drawCircle(
    center,
    r,
    paint
      ..color = const Color(0xd9ffffff)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .095,
  );
  canvas.drawCircle(
    center - Offset(r * .32, r * .4),
    r * .2,
    paint..style = PaintingStyle.fill,
  );
}

void sparkle(Canvas c, Offset center, double size, Color color) {
  c.save();
  c.translate(center.dx, center.dy);
  final path = Path()..moveTo(0, -size);
  for (int i = 0; i < 4; i++) {
    final end = Offset.fromDirection(i * math.pi / 2, size);
    path.quadraticBezierTo(0, 0, end.dx, end.dy);
  }
  c.drawPath(path, Paint()..color = color);
  c.restore();
}
