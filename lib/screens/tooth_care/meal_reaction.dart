import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../l10n/localization_service.dart';

enum MealReaction { celebrate, decline }

class MealMotion extends StatelessWidget {
  const MealMotion({
    super.key,
    required this.reaction,
    required this.motion,
    required this.child,
  });
  final MealReaction? reaction;
  final Animation<double> motion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: motion,
      child: child,
      builder: (_, face) {
        final t = reduced || reaction == null ? 1.0 : motion.value;
        double x = 0, y = 0, tilt = 0, stretch = 0;
        if (reaction == MealReaction.decline) {
          final p = (t / .56).clamp(0.0, 1.0);
          final shake = math.sin(5 * math.pi * p) * math.sin(math.pi * p);
          x = 19 * shake;
          y = -8 * math.sin(math.pi * p);
          tilt = .14 * shake;
        } else if (reaction == MealReaction.celebrate) {
          // Leave the mouth in place until the last sip or bite is finished.
          final p = ((t - .45) / .48).clamp(0.0, 1.0);
          final first = p < .56;
          final beat = first ? p / .56 : (p - .56) / .44;
          final arc = 4 * beat * (1 - beat);
          y = -arc * (first ? 31 : 18);
          tilt = arc * (first ? -.12 : .09);
          stretch = .055 * math.sin(2 * math.pi * beat);
        }
        return Transform.translate(
          offset: Offset(x, y),
          child: Transform.rotate(
            angle: tilt,
            child: Transform.scale(
              scaleX: 1 - stretch,
              scaleY: 1 + stretch,
              child: face,
            ),
          ),
        );
      },
    );
  }
}

class MealBubble extends StatelessWidget {
  const MealBubble({
    super.key,
    required this.reaction,
    required this.motion,
    this.compact = false,
  });
  final bool compact;
  final MealReaction reaction;
  final Animation<double> motion;

  @override
  Widget build(BuildContext context) {
    final happy = reaction == MealReaction.celebrate;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final color = happy ? const Color(0xff07826f) : const Color(0xffb74450);
    final message = context.tr(happy ? 'room_satisfied' : 'room_full');
    return AnimatedBuilder(
      animation: motion,
      child: Semantics(
        liveRegion: true,
        child: Container(
          key: ValueKey(happy ? 'meal-celebration' : 'meal-decline'),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: happy ? const Color(0xff76edd1) : const Color(0xffffbdab),
              width: 3,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x36264265),
                blurRadius: 12,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                happy ? Icons.favorite_rounded : Icons.pan_tool_rounded,
                color:
                    happy ? const Color(0xffff4581) : const Color(0xffff9940),
                size: 26,
              ),
              const SizedBox(width: 7),
              Text(
                message,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
      builder: (_, bubble) {
        final t = motion.value;
        final pop =
            reduced
                ? 1.0
                : Curves.easeOutBack.transform(
                  ((t - (happy ? .16 : 0)) / .13).clamp(0, 1),
                );
        final fade = happy && !reduced ? ((1 - t) / .1).clamp(0.0, 1.0) : 1.0;
        return Stack(
          children: [
            if (happy && !reduced)
              Positioned.fill(child: CustomPaint(painter: _HeartSpray(t))),
            Positioned(
              left: 25,
              right: 25,
              top: 0,
              height: compact ? 32 : 48,
              child: Transform.scale(
                scale: pop * fade,
                child: FittedBox(fit: BoxFit.scaleDown, child: bubble),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HeartSpray extends CustomPainter {
  const _HeartSpray(this.t);
  final double t;
  static final _heart =
      Path()
        ..moveTo(0, 9)
        ..cubicTo(-20, -4, -6, -15, 0, -7)
        ..cubicTo(6, -15, 20, -4, 0, 9)
        ..close();
  static const _colors = [
    Color(0xffff487f),
    Color(0xffffbd36),
    Color(0xff11cca8),
    Color(0xffa573f6),
  ];

  @override
  void paint(Canvas c, Size size) {
    final paint = Paint();
    for (var i = 0; i < 22; i++) {
      final p = ((t - .23 - (i % 6) * .064) / .44).clamp(0.0, 1.0);
      if (p == 0 || p == 1) continue;
      final side = i.isEven ? -1.0 : 1.0;
      final x =
          size.width / 2 +
          side * (78 + (59 + i % 5 * 11) * Curves.easeOut.transform(p));
      final y = 216 - (360 + i % 4 * 73) * p + 415 * p * p;
      c.save();
      c.translate(x, y);
      c.rotate(side * (p - .4) * (i % 3 == 0 ? 1.3 : 7));
      final scale = math.sin(math.pi * p);
      c.scale(scale);
      paint.color = _colors[i % 4];
      if (i % 3 == 0) {
        c.drawPath(_heart, paint);
      } else {
        c.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-3, -7, 6, 14),
            const Radius.circular(3),
          ),
          paint,
        );
      }
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_HeartSpray oldDelegate) => oldDelegate.t != t;
}
