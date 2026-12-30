import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'package:smiley_toothy/custom_widgets/porcelain_tooth.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../tooth_care/enamel.dart';

// Eye positions are measured in the original PNGs, including transparent padding.
enum ToothStatus {
  normal(Size(720, 624), Offset(266, 226), Offset(453, 226), 53),
  happy(Size(1080, 1080), Offset(378, 454), Offset(634, 454), 77),
  sad(Size(720, 637), Offset(266, 230), Offset(446, 230), 53),
  crash(Size(720, 821), Offset(260, 343), Offset(430, 343), 51);

  const ToothStatus(this.size, this.leftEye, this.rightEye, this.radius);

  final Size size;
  final Offset leftEye;
  final Offset rightEye;
  final double radius;

  String get asset =>
      this == happy ? 'assets/image/lovly_tooth.png' : 'assets/image/$name.png';
}

/// A face driven by its parent's clock, so it can pause with a guided step.
class ToothFace extends StatelessWidget {
  const ToothFace({
    super.key,
    required this.status,
    required this.clock,
    this.reaction = const AlwaysStoppedAnimation<double>(0),
    this.heartBurst,
    this.bite,
    this.bathing = false,
  });

  final ToothStatus status;
  final Animation<double> clock;
  final Animation<double> reaction;
  final Animation<double>? heartBurst;
  final Animation<double>? bite;
  final bool bathing;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return PorcelainTooth.asset(
      status.asset,
      frameBuilder: (context, child, frame, synchronous) {
        if (reducedMotion || child is! RawImage || child.image == null) {
          return child;
        }
        final face = CustomPaint(
          foregroundPainter: _FacePainter(
            status,
            child.image!,
            clock,
            reaction,
            bite,
            bathing,
            Listenable.merge([clock, reaction, bite]),
          ),
          // The happy face has two hearts baked into the PNG. Its painter
          // draws the base and both hearts separately to avoid static copies.
          child:
              status == ToothStatus.happy
                  ? SizedBox.fromSize(size: status.size)
                  : RepaintBoundary(child: child),
        );
        if (status != ToothStatus.happy || heartBurst == null) return face;
        return CustomPaint(
          foregroundPainter: _FloatingHearts(child.image!, clock, heartBurst!),
          child: face,
        );
      },
    );
  }
}

class AnimatedTooth extends StatefulWidget {
  const AnimatedTooth({
    super.key,
    required this.status,
    required this.onTap,
    this.plaque = 0,
    this.enamel,
    this.look = ProfileLook.classic,
    this.showEvolutionStars = true,
    this.frame,
    this.bite,
    this.bathing = false,
  });

  final double plaque;
  final EnamelPainter? enamel;
  final ProfileLook look;
  final bool showEvolutionStars;
  final ToothFrame? frame;
  final Animation<double>? bite;
  final bool bathing;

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
  late final _hearts = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1550),
  );

  @override
  void didUpdateWidget(AnimatedTooth oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status != oldWidget.status) _hearts.reset();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _idle.reset();
      _bounce.reset();
      _hearts.reset();
    } else if (!_idle.isAnimating) {
      _idle.repeat();
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    _bounce.dispose();
    _hearts.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final status = widget.status;
    final happy = status == ToothStatus.happy;
    final face = ToothOutfit(
      key: ValueKey(status),
      look: widget.look,
      asset: status.asset,
      showEvolutionStars: widget.showEvolutionStars,
      frame: widget.frame,
      child: CustomPaint(
        foregroundPainter:
            widget.enamel ??
            (widget.plaque > 0 ? EnamelPainter(widget.plaque) : null),
        child: ToothFace(
          status: status,
          clock: _idle,
          reaction: _bounce,
          heartBurst: happy ? _hearts : null,
          bite: widget.bite,
          bathing: widget.bathing,
        ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!reducedMotion && !_bounce.isAnimating) {
          _bounce.forward(from: 0);
          if (happy) {
            _hearts.forward(from: 0);
            HapticFeedback.lightImpact();
          }
        }
        widget.onTap();
      },
      child:
          reducedMotion
              ? face
              : AnimatedBuilder(
                animation:
                    widget.bite == null
                        ? _motion
                        : Listenable.merge([_motion, widget.bite]),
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
                  final chew = _chew(widget.bite?.value ?? 0);
                  final bounce = math.sin(2 * math.pi * tap) * (1 - tap);
                  final pulse = happy ? _heartbeat(_idle.value) : 0.0;
                  final wiggle =
                      happy
                          ? math.sin(10 * math.pi * tap) *
                              math.sin(math.pi * tap)
                          : 0.0;
                  return FractionalTranslation(
                    translation: Offset(
                      0.012 * wiggle,
                      -0.026 * breath - 0.09 * bounce + .024 * chew,
                    ),
                    child: Transform.rotate(
                      angle:
                          0.035 * math.sin(phase) +
                          0.08 * bounce +
                          0.032 * wiggle +
                          .036 * chew,
                      child: Transform.scale(
                        scaleX:
                            1 +
                            0.009 * breath -
                            0.045 * bounce +
                            pulse +
                            .042 * chew,
                        scaleY:
                            1 +
                            0.022 * breath +
                            0.075 * bounce +
                            pulse -
                            .055 * chew,
                        child: child,
                      ),
                    ),
                  );
                },
              ),
    );
  }
}

// Three jaw closures coincide with the crunches in care_bite.wav.
double _chew(double time) {
  double close(double peak) {
    final distance = ((time - peak) / .079).clamp(-1.0, 1.0);
    return .5 + .5 * math.cos(math.pi * distance);
  }

  return close(.33) + .89 * close(.50) + .77 * close(.67);
}

// A soft double beat every two seconds. No device feedback during idle motion.
double _heartbeat(double clock) {
  final phase = (clock * 4) % 1;
  double beat(double center) {
    final distance = ((phase - center) / 0.085).clamp(-1.0, 1.0);
    return (1 + math.cos(distance * math.pi)) / 2;
  }

  return 0.045 * beat(0.10) + 0.028 * beat(0.27);
}

// The upper heart is clear of the cheek except for the bottom left of
// its bounding box. Clip that corner out of every copy, including tap trails.
const _upperHeart = Rect.fromLTRB(810, 139, 978, 301);
final _upperMask =
    Path()
      ..moveTo(810, 139)
      ..lineTo(978, 139)
      ..lineTo(978, 301)
      ..lineTo(850, 301)
      ..lineTo(810, 215)
      ..close();

void _drawUpperHeart(Canvas canvas, ui.Image image, Paint paint) {
  canvas.translate(-_upperHeart.center.dx, -_upperHeart.center.dy);
  canvas.clipPath(_upperMask);
  canvas.drawImageRect(image, _upperHeart, _upperHeart, paint);
}

class _FloatingHearts extends CustomPainter {
  _FloatingHearts(this.image, this.idle, this.burst)
    : super(repaint: Listenable.merge([idle, burst]));

  final ui.Image image;
  final Animation<double> idle;
  final Animation<double> burst;

  static const _pink = ColorFilter.matrix([
    0.9,
    0,
    0,
    0,
    26,
    0,
    0.75,
    0,
    0,
    38,
    0.42,
    0,
    0.48,
    0,
    34,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    if (side == 0) return;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(side);
    final paint = Paint()..filterQuality = FilterQuality.medium;
    void heart(
      double x,
      double y,
      double width,
      double angle,
      double alpha,
      bool pink,
    ) {
      paint
        ..color = Colors.white.withValues(alpha: alpha)
        ..colorFilter = pink ? _pink : null;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle - .38);
      canvas.scale(width / _upperHeart.width);
      _drawUpperHeart(canvas, image, paint);
      canvas.restore();
    }

    // Stagger the trails along the cheeks, keeping the eyes and smile clear.
    for (var i = 0; i < 4; i++) {
      final t = (idle.value * 2 + i / 4) % 1;
      final wave = math.sin(t * 2 * math.pi);
      final left = i.isEven;
      final visibility = math.sin(t * math.pi);
      final x = left ? 0.15 - 0.06 * wave : 0.87 + 0.08 * wave;
      final y = left ? 0.70 - 0.58 * t : 0.29 - 0.25 * t;
      heart(
        x,
        y,
        (left ? 0.096 : 0.075) * (0.5 + visibility * 0.5),
        wave * 0.32,
        visibility,
        i == 0 || i == 3,
      );
    }

    if (burst.value > 0 && burst.value < 1) {
      for (var i = 0; i < 8; i++) {
        final pair = i ~/ 2;
        final t = (burst.value * 1.25 - pair * 0.08).clamp(0.0, 1.0);
        if (t == 0 || t == 1) continue;
        final direction = i.isEven ? -1.0 : 1.0;
        final spread = Curves.easeOutCubic.transform(t);
        final sway = math.sin(t * math.pi * 2 + i);
        // Fan each pair around the face, then drift up as they fade.
        final angle = (1.46 - pair * 0.46) * spread;
        final radius = 0.24 + 0.28 * spread;
        final x = 0.5 + direction * radius * math.cos(angle) + 0.018 * sway;
        final y = 0.59 - radius * math.sin(angle) - 0.16 * t;
        final fade = math.sin(math.pi * t);
        heart(
          x,
          y,
          (0.075 + 0.022 * (i % 3)) * math.sqrt(fade),
          0.42 * sway,
          math.min(1, fade * 2),
          i % 3 != 0,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FloatingHearts old) =>
      image != old.image || idle != old.idle || burst != old.burst;
}

class _FacePainter extends CustomPainter {
  _FacePainter(
    this.status,
    this.image,
    this.idle,
    this.bounce,
    this.bite,
    this.bathing,
    Listenable motion,
  ) : super(repaint: motion);

  final ToothStatus status;
  final ui.Image image;
  final Animation<double> idle;
  final Animation<double> bounce;
  final Animation<double>? bite;
  final bool bathing;

  late final _texture =
      Paint()
        ..shader = ui.ImageShader(
          image,
          TileMode.clamp,
          TileMode.clamp,
          Matrix4.identity().storage,
          filterQuality: FilterQuality.low,
        );

  @override
  void paint(Canvas canvas, Size size) {
    // Two staggered blinks per loop. Close quickly and open more slowly.
    final seconds = idle.value * 8;
    final elapsed = seconds - (seconds < 5.6 ? 2.1 : 5.6);
    final blink = Curves.easeInOut.transform(
      (elapsed < 0.1 ? elapsed / 0.1 : (0.26 - elapsed) / 0.13).clamp(0.0, 1.0),
    );

    final closed = bathing ? 1.0 : math.max(blink, _chew(bite?.value ?? 0));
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
    if (status == ToothStatus.happy) _paintHappy(canvas);
    _drawExpression(canvas, seconds, closed);
    if (closed > 0) {
      _drawEye(canvas, status.leftEye, closed);
      _drawEye(canvas, status.rightEye, closed);
    }
    canvas.restore();
  }

  // The lower heart touches the enamel. Only the red silhouette moves;
  // the narrow strip of cheek behind it stays attached to the face.
  static final _cheekHeart =
      Path()
        ..moveTo(791, 377)
        ..cubicTo(791, 337, 839, 319, 869, 366)
        ..lineTo(880, 334)
        ..lineTo(957, 334)
        ..lineTo(957, 482)
        ..lineTo(856, 482)
        ..lineTo(846, 471)
        ..cubicTo(832, 449, 791, 411, 791, 377)
        ..close();

  static final _faceMask =
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & ToothStatus.happy.size)
        ..addPath(_upperMask, Offset.zero)
        ..addRect(const Rect.fromLTRB(783, 333, 957, 477));

  static final _cheek = Path()
    ..moveTo(751, 309)
    ..lineTo(840, 309)
    ..cubicTo(856, 368, 854, 435, 838, 503)
    ..lineTo(751, 503)
    ..close();
  // Feather both joins into intact enamel, outside the moving heart.
  static final _cheekFade = ui.Vertices(
    ui.VertexMode.triangleStrip,
    [
      for (final y in [309.0, 331.0, 479.0, 503.0]) ...[
        Offset(751, y),
        Offset(856, y),
      ],
    ],
    colors: const [
      Colors.transparent,
      Colors.transparent,
      Colors.white,
      Colors.white,
      Colors.white,
      Colors.white,
      Colors.transparent,
      Colors.transparent,
    ],
  );
  static final _cheekPaint = Paint()
    ..shader = ui.Gradient.radial(
      const Offset(426, 399),
      425,
      const [
        Color(0x00e1f5ff),
        Color(0xffcbeafa),
        Color(0xff9ed3f3),
        Color(0xff6bb9ed),
        Color(0xff62b5eb),
        Color(0xff8dccf6),
        Color(0xffd9faff),
      ],
      const [.78, .85, .898, .94, .968, .988, 1],
    );

  void _paintHappy(Canvas canvas) {
    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas.save();
    canvas.clipPath(_faceMask);
    canvas.drawImage(image, Offset.zero, paint);
    canvas.restore();

    // Follow the curved enamel rim rather than shading a flat rectangle.
    // Blend into the original cheek before reaching the heart cutout.
    canvas.save();
    canvas.clipPath(_cheek);
    canvas.drawVertices(_cheekFade, BlendMode.srcIn, _cheekPaint);
    canvas.restore();

    final phase = idle.value * 8 * math.pi;
    final tap = math.sin(bounce.value * math.pi);
    final lower =
        1 + .035 * math.sin(phase) + 2.6 * _heartbeat(idle.value) + .1 * tap;
    canvas.save();
    canvas.translate(
      876 + 8 * math.cos(phase),
      404 - 9 * math.sin(phase) - 10 * tap,
    );
    canvas.rotate(.075 * math.sin(phase));
    canvas.scale(lower);
    canvas.translate(-868, -405);
    canvas.clipPath(_cheekHeart);
    const bounds = Rect.fromLTRB(786, 333, 957, 478);
    canvas.drawImageRect(image, bounds, bounds, paint);
    canvas.restore();

    final following = phase - .85;
    final upper =
        1 +
        .04 * math.sin(following) +
        2.8 * _heartbeat(idle.value - .024) +
        .12 * tap;
    canvas.save();
    canvas.translate(
      898 + 9 * math.sin(following),
      218 - 10 * math.sin(following) - 16 * tap,
    );
    canvas.rotate(-.08 * math.cos(following));
    canvas.scale(upper);
    _drawUpperHeart(canvas, image, paint);
    canvas.restore();
  }

  // A single contour for the entire smile. A slight delay between the
  // corners and jaw lets the grin open and settle without a second lip.
  void _lovelySmile(Canvas canvas, double seconds, double reaction) {
    final phase = seconds * math.pi / 2;
    final smile = .5 - .5 * math.cos(phase);
    final lift = smile + (1 - smile) * reaction;
    final jaw = .5 - .5 * math.cos(phase - .32);
    final t = ((jaw - .28) / .72).clamp(0.0, 1.0);
    final relaxed = t * t * (3 - 2 * t);
    final open = relaxed + (1 - relaxed) * reaction;
    final progress = bite?.value ?? 0;
    double ease(double start, double end) => Curves.easeInOut.transform(
      ((progress - start) / (end - start)).clamp(0.0, 1.0),
    );
    final eating = ease(0, .17) * (1 - ease(.77, 1));
    final squeeze = _chew(progress);
    final gape =
        (1 - squeeze) * (1 - .63 * ease(.27, .34) - .37 * ease(.63, .74));
    double blend(double idle, double active) => idle + (active - idle) * eating;
    final w = blend(73 + 17 * lift, 54 + 23 * gape);
    final y = blend(559 - 16 * lift, 577 - 5 * gape);
    final tilt = blend(1.5 + 2 * math.sin(phase), 0);
    final top = blend(604 - 26 * lift, 594 - 87 * gape);
    final bottom = blend(619 - 16 * lift + 69 * open, 603 + 75 * gape);
    canvas.save();
    canvas.translate(505 + 10 * eating * math.sin(progress * 19), 0);

    // Feather out the printed smile inside the pale centre of the enamel.
    canvas.save();
    canvas.translate(0, 575);
    canvas.scale(1, .54);
    const cover = Rect.fromLTRB(-126, -126, 126, 126);
    canvas.drawOval(
      cover,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xffeffaff), Color(0xffe7f7ff), Color(0x00e7f7ff)],
          stops: [0, .73, 1],
          radius: .5,
        ).createShader(cover),
    );
    canvas.restore();

    for (final side in [-1.0, 1.0]) {
      final center = Offset(
        (176 + 6 * squeeze) * side,
        550 - 8 * lift + 10 * eating,
      );
      final blush = Rect.fromCenter(
        center: center,
        width: 140 + 38 * squeeze,
        height: 95 + 24 * squeeze,
      );
      canvas.drawOval(
        blush,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(
                0xffff6c94,
              ).withValues(alpha: .28 * lift + .34 * squeeze),
              const Color(0x00ff7494),
            ],
          ).createShader(blush),
      );
    }

    final mouth =
        Path()
          ..moveTo(-w, y - tilt)
          ..cubicTo(-w * .54, top, w * .55, top, w, y + tilt)
          ..cubicTo(w * .64, bottom, -w * .63, bottom, -w, y - tilt)
          ..close();
    canvas.drawShadow(mouth, const Color(0xff4f9ccc), 3, false);
    canvas.drawPath(
      mouth,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff270f25), Color(0xff590e2c), Color(0xff912049)],
        ).createShader(mouth.getBounds()),
    );
    canvas.save();
    canvas.clipPath(mouth);
    // The tongue rises from the lower edge and stays inside the lips.
    final tongue = Rect.fromCenter(
      center: Offset(2, blend(639 + 5 * open, 631 + 10 * gape)),
      width: 112,
      height: 66,
    );
    canvas.drawOval(
      tongue,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffff9eac), Color(0xfff34470), Color(0xffd4225f)],
        ).createShader(tongue),
    );
    canvas.restore();
    canvas.drawPath(
      mouth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xff430f25),
    );
    canvas.restore();
  }

  void _drawExpression(Canvas canvas, double seconds, double closed) {
    // Brows lead the smile slightly. A tap exaggerates the same expression.
    final phase = seconds * math.pi / 2;
    final reaction = math.pow(math.sin(math.pi * bounce.value), 2).toDouble();
    final lift = 0.5 - 0.5 * math.cos(phase * 2);
    final smile = 0.5 - 0.5 * math.cos(phase - 0.28);
    final amount = smile + (1 - smile) * reaction;
    final grin = math.max(
      reaction,
      Curves.easeInOut.transform(((smile - 0.52) / 0.48).clamp(0.0, 1.0)),
    );
    final arch = 0.72 * lift + 0.28 * smile + 0.58 * reaction - 0.22 * closed;
    final tilt = 0.22 * math.sin(phase);

    switch (status) {
      case ToothStatus.normal:
        _brow(canvas, const Rect.fromLTRB(215, 115, 292, 151), arch + tilt);
        _brow(canvas, const Rect.fromLTRB(425, 115, 504, 151), arch - tilt);
        _mouth(
          canvas,
          const Rect.fromLTRB(299, 303, 421, 340),
          amount,
          7,
          -9,
          6,
        );
        _grin(canvas, Offset(360, 333 + 10 * amount), 43, grin);
      case ToothStatus.happy:
        _brow(canvas, const Rect.fromLTRB(304, 307, 415, 365), arch - tilt);
        _brow(canvas, const Rect.fromLTRB(605, 307, 710, 365), arch + tilt);
        _lovelySmile(canvas, seconds, reaction);
      case ToothStatus.sad:
        _brow(canvas, const Rect.fromLTRB(212, 132, 307, 176), arch + tilt);
        _brow(canvas, const Rect.fromLTRB(400, 132, 498, 176), arch - tilt);
        final quiver = 2.8 * math.sin(phase * 10) * amount;
        _mouth(
          canvas,
          const Rect.fromLTRB(265, 304, 442, 375),
          amount,
          -7,
          7,
          -5,
          shift: quiver,
        );
      case ToothStatus.crash:
        _brow(
          canvas,
          const Rect.fromLTRB(197, 250, 282, 306),
          arch - tilt,
          slant: 1,
        );
        _brow(
          canvas,
          const Rect.fromLTRB(402, 250, 490, 306),
          arch + tilt,
          slant: -1,
        );
        // Keep the lower right edge anchored where the brush meets the lip.
        _mouth(
          canvas,
          const Rect.fromLTRB(229, 413, 453, 530),
          amount,
          7,
          4,
          13,
          anchorRight: true,
        );
    }
  }

  void _brow(Canvas canvas, Rect brow, double lift, {int slant = 0}) {
    final height = (brow.height * lift * 0.34).clamp(-1.0, 25.0);
    _patch(canvas, brow, const EdgeInsets.fromLTRB(14, 36, 14, 2), (x, y) {
      final weight = slant == 0 ? 1 - 0.32 * x.abs() : 0.56 + 0.44 * x * slant;
      return Offset(0, -height * weight);
    }, slant: slant);
  }

  void _grin(Canvas canvas, Offset center, double width, double open) {
    if (open <= 0) return;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(width);
    final edge = -0.48 * open * open;
    final mouth =
        Path()
          ..moveTo(-open, edge)
          ..quadraticBezierTo(0, -edge - 0.38 * open, open, edge)
          ..cubicTo(
            0.64 * open,
            0.77 * open,
            -0.64 * open,
            0.77 * open,
            -open,
            edge,
          )
          ..close();
    canvas.drawPath(mouth, Paint()..color = const Color(0xFF380922));
    canvas.clipPath(mouth);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, 0.55),
        width: 1.32 * open,
        height: 0.7 * open,
      ),
      Paint()..color = const Color(0xFFFF627D),
    );
    canvas.restore();
  }

  void _mouth(
    Canvas canvas,
    Rect mouth,
    double amount,
    double width,
    double corners,
    double middle, {
    double shift = 0,
    bool anchorRight = false,
  }) {
    _patch(canvas, mouth, const EdgeInsets.fromLTRB(26, 19, 26, 35), (x, y) {
      final curve = x * x;
      final dy = corners * curve + middle * (1 - curve);
      final weight = anchorRight ? (1 - x).clamp(0.0, 1.0) : 1.0;
      return Offset(
            x * width * amount + shift,
            (dy + (y - 0.5) * 12 * (1 - curve)) * amount,
          ) *
          weight;
    });
  }

  // Bend only the feature's own pixels, retaining the PNG's highlights and
  // shading. A stationary outer row on each side joins it to the untouched face.
  void _patch(
    Canvas canvas,
    Rect feature,
    EdgeInsets padding,
    Offset Function(double x, double y) move, {
    int slant = 0,
  }) {
    final bounds = padding.inflateRect(feature);
    final rows = [bounds.top, feature.top, feature.bottom, bounds.bottom];
    final source = <Offset>[];
    final target = <Offset>[];
    for (var row = 0; row < 4; row++) {
      for (var col = 0; col < 7; col++) {
        final x = (col - 3) / 2;
        final px = switch (col) {
          0 => bounds.left,
          6 => bounds.right,
          _ => feature.center.dx + x * feature.width / 2,
        };
        // Follow the diagonal brows on the cracked tooth without pulling
        // the top of the eye upwards with the brow.
        final inset =
            slant != 0 && row >= 2
                ? 33.0 * math.pow(((x * slant + 1) / 2).clamp(0.0, 1.0), 2.5)
                : 0.0;
        final point = Offset(px, rows[row] - inset);
        final fixed = row == 0 || row == 3 || col == 0 || col == 6;
        source.add(point);
        target.add(fixed ? point : point + move(x, row - 1.0));
      }
    }
    final mesh = ui.Vertices(
      ui.VertexMode.triangles,
      target,
      textureCoordinates: source,
      indices: _indices,
    );
    canvas.drawVertices(mesh, BlendMode.srcOver, _texture);
    mesh.dispose();
  }

  static final _indices = [
    for (final start in [0, 7, 14])
      for (var i = start; i < start + 6; i++) ...[
        i,
        i + 1,
        i + 7,
        i + 7,
        i + 1,
        i + 8,
      ],
  ];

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
  bool shouldRepaint(_FacePainter oldDelegate) =>
      oldDelegate.status != status ||
      oldDelegate.image != image ||
      oldDelegate.idle != idle ||
      oldDelegate.bounce != bounce ||
      oldDelegate.bite != bite ||
      oldDelegate.bathing != bathing;
}
