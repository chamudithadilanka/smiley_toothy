import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../l10n/localization_service.dart';
import 'room_art.dart' show bedroomWindowScale;
import 'sheet_wardrobe.dart';

/// Aligned with the bottom-centred 400 x 470 scene, including the extra
/// wall above the bed on tall screens.
class BedroomCurtains extends StatelessWidget {
  const BedroomCurtains({
    super.key,
    required this.closed,
    required this.onToggle,
    required this.child,
  });

  final bool closed;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = math.min(box.maxWidth / 400, box.maxHeight / 470);
      final height = box.maxHeight - 187 * scale;
      final edge = (box.maxWidth - 400 * scale) / 2;
      final topArea = box.maxHeight - 389 * scale;
      final label = context.tr(closed ? 'curtains_open' : 'curtains_close');
      return Stack(
        children: [
          Positioned(
            top: 0,
            left: edge,
            width: 400 * scale,
            height: height,
            child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: closed ? 1.0 : 0.0),
                curve: Curves.easeInOutCubic,
                duration:
                    MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 680),
                builder:
                    (_, amount, _) => CustomPaint(painter: _Drapes(amount)),
              ),
            ),
          ),
          Positioned.fill(child: child),
          Positioned(
            top: 0,
            left: (box.maxWidth - 350 * bedroomWindowScale * scale) / 2,
            width: 350 * bedroomWindowScale * scale,
            height: topArea,
            child: Semantics(
              label: label,
              button: true,
              toggled: closed,
              child: GestureDetector(
                key: const ValueKey('bed-curtains'),
                behavior: HitTestBehavior.opaque,
                onTap: onToggle,
              ),
            ),
          ),
          // The bed has a square gesture area. Keep taps on the exposed
          // side panels separate from the lamp and blanket controls.
          for (final rect in [
            const Rect.fromLTWH(78, 0, 48, 26),
            const Rect.fromLTWH(274, 0, 48, 41),
          ])
            Positioned(
              left: edge + rect.left * scale,
              top: topArea + rect.top * scale,
              width: rect.width * scale,
              height: rect.height * scale,
              child: GestureDetector(
                excludeFromSemantics: true,
                behavior: HitTestBehavior.opaque,
                onTap: onToggle,
              ),
            ),
          Positioned(
            right: edge + 6 * scale,
            top: 32 * scale,
            width: 74 * scale,
            height: 92 * scale,
            child: const SheetWardrobe(),
          ),
        ],
      );
    },
  );
}

class _Drapes extends CustomPainter {
  const _Drapes(this.closed);
  final double closed;

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    final scale = size.width / 400;
    final height = size.height / scale;
    c.save();
    c.scale(scale);
    c.translate(200 * (1 - bedroomWindowScale), 0);
    c.scale(bedroomWindowScale, 1);
    // Brass rail with round finials.
    const rail = Rect.fromLTWH(27, 10, 346, 8);
    c.drawRRect(
      RRect.fromRectAndRadius(rail, const Radius.circular(4)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffffd272), Color(0xfffff1b0), Color(0xffb06739)],
        ).createShader(rail),
    );
    for (final flip in [false, true]) {
      c.save();
      if (flip) {
        c.translate(400, 0);
        c.scale(-1, 1);
      }
      const knob = Rect.fromLTWH(16, 4, 20, 20);
      c.drawOval(
        knob,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.4, -.45),
            radius: .82,
            colors: [Color(0xfffff4c0), Color(0xffffca61), Color(0xffbc653b)],
          ).createShader(knob),
      );
      _panel(c, height);
      c.restore();
    }
    c.restore();
  }

  void _panel(Canvas c, double height) {
    // First release the tiebacks, then let the pleats slide along the rail.
    final release = (closed * 3).clamp(0.0, 1.0);
    final tie = 62 + (height - 283) * .61;
    final top = 156 + 45 * closed;
    final waist = 93 + 108 * closed;
    final hem = 123 + 78 * closed;
    final end = height - 12;
    final outer = 50 - release * 6;
    final edge =
        Path()
          ..moveTo(top, 21)
          ..cubicTo(
            top,
            tie * .78,
            waist + (1 - closed) * 12,
            tie - 8,
            waist,
            tie,
          )
          ..cubicTo(waist, tie + 34, hem, end - 88, hem, end);
    final panel = Path.from(edge);
    final step = (hem - 35) / 5;
    for (int i = 0; i < 5; i++) {
      final x = hem - step * i;
      panel.quadraticBezierTo(x - step / 2, end + 12, x - step, end);
    }
    panel
      ..quadraticBezierTo(33, tie + 61, outer, tie)
      ..quadraticBezierTo(43, tie * .62, 44, 21)
      ..lineTo(top, 21)
      ..close();
    c.drawShadow(panel, const Color(0xff171239), 6, false);
    for (int i = 0; i < 6; i++) {
      final x = 50 + (top - 12 - 50) * i / 5;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 8, 10, 19),
          const Radius.circular(5),
        ),
        Paint()
          ..color = const Color(0xffffd277)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    c.drawPath(panel, Paint()..color = const Color(0xff483183));
    c.save();
    c.clipPath(panel);
    // Shape each fold along the same gathered waist as the fabric.
    for (int i = 0; i < 5; i++) {
      final f = i / 5;
      final a = 44 + (top - 44) * f;
      final b = outer + (waist - outer) * f;
      final d = 35 + (hem - 35) * f;
      final w = (top - 44) / 5;
      final fold =
          Path()
            ..moveTo(a, 21)
            ..quadraticBezierTo(a, tie * .65, b, tie)
            ..quadraticBezierTo(d, tie + 42, d, end + 12)
            ..lineTo(hem + 2, end + 12)
            ..lineTo(top + 2, 21)
            ..close();
      c.drawPath(
        fold,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0xff6944ae),
              Color(0xffb38af4),
              Color(0xff9264db),
              Color(0xff503591),
            ],
            stops: [0, .29, .63, 1],
          ).createShader(Rect.fromLTWH(a, 21, w, height)),
      );
    }
    c.drawRect(
      Offset.zero & Size(204, height),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00ffb4f3), Color(0x30f69cde), Color(0x550e215f)],
        ).createShader(Rect.fromLTWH(0, 21, 204, height)),
    );
    final trim =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = const Color(0xffffde9c);
    c.drawPath(edge, trim);
    c.drawPath(
      panel,
      trim
        ..strokeWidth = 3
        ..color = const Color(0x88ffe1b2),
    );
    for (int i = 0; i < 5; i++) {
      final center = Offset(59 + (i * 31) % 111.0, 37.0 + i * 39);
      final r = i.isEven ? 5.0 : 3.0;
      c.drawPath(
        Path()
          ..moveTo(center.dx, center.dy - r * 1.45)
          ..relativeLineTo(r * .28, r)
          ..relativeLineTo(r * .75, r * .45)
          ..relativeLineTo(-r * .75, r * .45)
          ..relativeLineTo(-r * .28, r)
          ..relativeLineTo(-r * .28, -r)
          ..relativeLineTo(-r * .75, -r * .45)
          ..relativeLineTo(r * .75, -r * .45)
          ..close(),
        Paint()..color = const Color(0xffffe7ae),
      );
    }
    c.restore();
    if (release < 1) {
      c.save();
      c.translate(72, tie);
      c.scale(1 - release);
      final band =
          Path()
            ..moveTo(-23, -3)
            ..quadraticBezierTo(0, 6, 23, 0);
      c.drawPath(
        band,
        Paint()
          ..color = const Color(0xffb76340)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11
          ..strokeCap = StrokeCap.round,
      );
      c.drawPath(
        band,
        Paint()
          ..color = const Color(0xffffd87f)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round,
      );
      c.drawLine(
        const Offset(2, 4),
        const Offset(2, 19),
        Paint()
          ..color = const Color(0xffffde88)
          ..strokeWidth = 3,
      );
      c.drawPath(
        Path()
          ..moveTo(2, 13)
          ..quadraticBezierTo(8, 15, 10, 30)
          ..quadraticBezierTo(2, 34, -6, 30)
          ..quadraticBezierTo(-4, 15, 2, 13),
        Paint()..color = const Color(0xffffb94c),
      );
      c.drawCircle(
        const Offset(2, 2),
        9,
        Paint()..color = const Color(0xfffff2b0),
      );
      c.drawCircle(
        const Offset(2, 2),
        6,
        Paint()..color = const Color(0xffff936e),
      );
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Drapes old) => closed != old.closed;
}
