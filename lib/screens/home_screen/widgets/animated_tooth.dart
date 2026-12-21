import 'dart:math' as math;

import 'package:flutter/material.dart';

// Eye positions are measured in the original PNGs, including transparent padding.
enum ToothStatus {
  normal(Size(720, 624), Offset(266, 226), Offset(453, 226), 53),
  happy(Size(1080, 1080), Offset(383, 465), Offset(617, 465), 71),
  sad(Size(720, 637), Offset(266, 230), Offset(446, 230), 53),
  crash(Size(720, 821), Offset(260, 343), Offset(430, 343), 51);

  const ToothStatus(this.size, this.leftEye, this.rightEye, this.radius);

  final Size size;
  final Offset leftEye;
  final Offset rightEye;
  final double radius;

  String get asset => 'assets/image/$name.png';
}

class AnimatedTooth extends StatefulWidget {
  const AnimatedTooth({super.key, required this.status, required this.onTap});

  final ToothStatus status;
  final VoidCallback onTap;

  @override
  State<AnimatedTooth> createState() => _AnimatedToothState();
}

class _AnimatedToothState extends State<AnimatedTooth>
    with TickerProviderStateMixin {
  late final _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );
  late final _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 580),
  );
  late final _motion = Listenable.merge([_idle, _bounce]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _idle.reset();
      _bounce.reset();
    } else if (!_idle.isAnimating) {
      _idle.repeat();
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final status = widget.status;
    final face = CustomPaint(
      key: ValueKey(status),
      foregroundPainter: reducedMotion ? null : _Eyelids(status, _idle),
      child: RepaintBoundary(
        child: Image.asset(status.asset, fit: BoxFit.contain),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!reducedMotion && !_bounce.isAnimating) _bounce.forward(from: 0);
        widget.onTap();
      },
      child:
          reducedMotion
              ? face
              : AnimatedBuilder(
                animation: _motion,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  switchInCurve: Curves.easeInOut,
                  switchOutCurve: Curves.easeInOut,
                  child: face,
                ),
                builder: (context, child) {
                  final phase = 2 * math.pi * _idle.value;
                  final breath = math.sin(2 * phase);
                  final tap = _bounce.value;
                  final bounce = math.sin(2 * math.pi * tap) * (1 - tap);
                  return FractionalTranslation(
                    translation: Offset(0, -0.026 * breath - 0.09 * bounce),
                    child: Transform.rotate(
                      angle: 0.035 * math.sin(phase) + 0.08 * bounce,
                      child: Transform.scale(
                        scaleX: 1 + 0.009 * breath - 0.045 * bounce,
                        scaleY: 1 + 0.022 * breath + 0.075 * bounce,
                        child: child,
                      ),
                    ),
                  );
                },
              ),
    );
  }
}

class _Eyelids extends CustomPainter {
  _Eyelids(this.status, this.idle) : super(repaint: idle);

  final ToothStatus status;
  final Animation<double> idle;

  @override
  void paint(Canvas canvas, Size size) {
    // Two staggered blinks per loop. Close quickly and open more slowly.
    final seconds = idle.value * 8;
    final elapsed = seconds - (seconds < 5.6 ? 2.1 : 5.6);
    if (elapsed <= 0 || elapsed >= 0.26) return;
    final closed = Curves.easeInOut.transform(
      (elapsed < 0.1 ? elapsed / 0.1 : (0.26 - elapsed) / 0.13).clamp(0.0, 1.0),
    );

    // Match Image.asset's centered BoxFit.contain for any screen size.
    final scale = math.min(
      size.width / status.size.width,
      size.height / status.size.height,
    );
    canvas.save();
    canvas.translate(
      (size.width - status.size.width * scale) / 2,
      (size.height - status.size.height * scale) / 2,
    );
    canvas.scale(scale);
    _drawEye(canvas, status.leftEye, closed);
    _drawEye(canvas, status.rightEye, closed);
    canvas.restore();
  }

  void _drawEye(Canvas canvas, Offset center, double closed) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(status.radius);
    const bounds = Rect.fromLTRB(-1.06, -1.02, 1.06, 1.04);
    canvas.clipPath(Path()..addOval(bounds));
    final lid =
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE0EFF8), Color(0xFFF6FCFF), Color(0xFFE5F4FC)],
          ).createShader(bounds);
    final upper = -1.3 + 1.32 * closed;
    final lower = 1.1 - 1.08 * closed;
    final edge =
        Path()
          ..moveTo(-1.1, upper)
          ..quadraticBezierTo(0, upper + 0.48, 1.1, upper);
    final cover =
        Path.from(edge)
          ..lineTo(1.1, -1.4)
          ..lineTo(-1.1, -1.4)
          ..close()
          ..moveTo(-1.1, lower)
          ..quadraticBezierTo(0, lower + 0.48, 1.1, lower)
          ..lineTo(1.1, 1.4)
          ..lineTo(-1.1, 1.4)
          ..close();
    canvas.drawPath(cover, lid);
    canvas.drawPath(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.12
        ..color = const Color(0xFF102451),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Eyelids oldDelegate) =>
      oldDelegate.status != status || oldDelegate.idle != idle;
}
