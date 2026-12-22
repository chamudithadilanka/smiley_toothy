import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';

import '../brushing_routine.dart';

extension MouthAction on BrushAction {
  bool get showsMouth => switch (this) {
    BrushAction.left ||
    BrushAction.right ||
    BrushAction.inside ||
    BrushAction.top ||
    BrushAction.all ||
    BrushAction.tongue ||
    BrushAction.floss => true,
    _ => false,
  };
}

/// A deterministic pass over one row. Seeking or pausing the guide also
/// seeks or pauses the brush, the foam and the marks on individual teeth.
class MouthPass {
  const MouthPass._(this.action, this.lower, this.right, this.fraction);
  final BrushAction action;
  final bool lower;
  final bool right;
  final double fraction;

  factory MouthPass.at(BrushAction step, double progress) {
    const surfaces = [
      BrushAction.left,
      BrushAction.right,
      BrushAction.inside,
      BrushAction.top,
    ];
    // Interval.transform may return slightly less than 0.5 at a jaw change.
    var t = (progress.clamp(0.0, 1.0) * 1000000).round() / 1000000;
    if (step == BrushAction.all) {
      final part = (t * surfaces.length).floor().clamp(0, surfaces.length - 1);
      step = surfaces[part];
      t = t * surfaces.length - part;
    }
    if (step == BrushAction.tongue) return MouthPass._(step, false, false, t);
    final count = step == BrushAction.top ? 4 : 2;
    final pass = (t * count).floor().clamp(0, count - 1);
    return MouthPass._(
      step,
      pass >= count ~/ 2,
      step == BrushAction.right || (step == BrushAction.top && pass.isOdd),
      t * count - pass,
    );
  }

  String get label {
    if (action == BrushAction.tongue) return action.label;
    final row = lower ? 'lower' : 'upper';
    final side = switch (action) {
      BrushAction.inside => 'inside',
      BrushAction.floss => 'floss',
      _ => right ? 'right' : 'left',
    };
    return localization.t('guide_${row}_$side');
  }

  // Pause briefly on each crown, travelling smoothly to the next one.
  double position(int count) {
    final cursor = fraction * count;
    final index = cursor.floor();
    final mix = ((cursor - index - 0.32) / 0.68).clamp(0.0, 1.0);
    return math.min(count - 1.0, index + mix * mix * (3 - 2 * mix));
  }

  double remaining(int order, int count) =>
      1 - ((fraction * count - order) / 0.66).clamp(0.0, 1.0);
}

class MouthDemo extends StatefulWidget {
  const MouthDemo({
    super.key,
    required this.action,
    required this.progress,
    required this.seconds,
  });
  final BrushAction action;
  final Animation<double> progress;
  final int seconds;

  @override
  State<MouthDemo> createState() => _MouthDemoState();
}

class _MouthDemoState extends State<MouthDemo> {
  late MouthPass _target;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    _target = MouthPass.at(widget.action, widget.progress.value);
    widget.progress.addListener(_onFrame);
  }

  void _onFrame() {
    final next = MouthPass.at(widget.action, widget.progress.value);
    if (next.action != _target.action ||
        next.lower != _target.lower ||
        next.right != _target.right) {
      setState(() => _target = next);
    }
  }

  @override
  void didUpdateWidget(MouthDemo oldWidget) {
    super.didUpdateWidget(oldWidget);
    oldWidget.progress.removeListener(_onFrame);
    _listen();
  }

  @override
  void dispose() {
    widget.progress.removeListener(_onFrame);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final pass = _target;
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0x50032563),
            border: Border.all(color: Colors.white30),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            widget.action == BrushAction.all && pass.action == BrushAction.top
                ? '${pass.action.label} · ${pass.label}'
                : pass.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 21),
            child: RepaintBoundary(
              child: CustomPaint(
                foregroundPainter: _MouthPainter(
                  pass,
                  widget.action,
                  widget.progress,
                  widget.seconds,
                  reduced,
                ),
                // Keep the enamel and gums cached while the brush moves.
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size.infinite,
                    isComplex: true,
                    painter: _MouthPainter.base(pass),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MouthPainter extends CustomPainter {
  _MouthPainter(
    this.target,
    this.action,
    this.progress,
    this.seconds,
    this.reduced,
  ) : super(repaint: reduced ? null : progress);
  _MouthPainter.base(MouthPass pass) : this(pass, pass.action, null, 0, false);
  final MouthPass target;
  final BrushAction action;
  final Animation<double>? progress;
  final int seconds;
  final bool reduced;

  @override
  void paint(Canvas canvas, Size size) {
    final base = progress == null;
    final t = progress?.value ?? 0;
    final pass = base ? target : MouthPass.at(action, t);
    final scale = math.min(size.width / 360, size.height / 224);
    if (scale <= 0) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-180, -112);
    final demo = _Mouth(canvas, pass, reduced ? 0 : t * seconds, reduced);
    if (pass.action == BrushAction.inside || pass.action == BrushAction.top) {
      if (pass.lower) {
        canvas.translate(0, 224);
        canvas.scale(1, -1);
      }
      if (base) {
        demo.archBase();
      } else {
        demo.arch();
      }
    } else if (base) {
      demo.frontBase();
    } else {
      demo.front();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MouthPainter old) =>
      action != old.action ||
      target.action != old.target.action ||
      target.lower != old.target.lower ||
      progress != old.progress ||
      seconds != old.seconds ||
      reduced != old.reduced ||
      reduced;
}

class _Mouth {
  _Mouth(this.c, this.pass, this.time, this.reduced);
  final Canvas c;
  final MouthPass pass;
  final double time;
  final bool reduced;
  double get phase => time * math.pi * 2;
  double get stroke => math.sin(phase * 1.6);

  static const _gum = [Color(0xffffa9aa), Color(0xffff7387), Color(0xffda4267)];
  static const _ivory = [Colors.white, Color(0xfff6fdff), Color(0xffc0e3f6)];
  static const _mint = [
    Color(0xffb1ffe2),
    Color(0xff36e7b5),
    Color(0xff039b91),
  ];
  static const _edges = [0.0, 29.0, 54.0, 77.0, 96.0, 112.0, 126.0, 137.0];

  Paint _shade(Rect rect, List<Color> colors, {bool horizontal = false}) =>
      Paint()
        ..shader = LinearGradient(
          begin: horizontal ? Alignment.centerLeft : Alignment.topCenter,
          end: horizontal ? Alignment.centerRight : Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect);

  Paint _line(Color color, double width) =>
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

  void _dot(Offset center, double r, Color color) =>
      c.drawCircle(center, r, Paint()..color = color);

  Offset _root(int index, bool lower) {
    final i = index < 7 ? 6 - index : index - 7;
    final x = (_edges[i] + _edges[i + 1]) / 2;
    final depth = math.pow(x / 137, 2).toDouble();
    return Offset(
      180 + (index < 7 ? -x : x),
      lower ? 188 - 34 * depth : 34 + 17 * depth,
    );
  }

  double _height(int i, bool lower) {
    const heights = [51.0, 46.0, 48.0, 42.0, 38.0, 34.0, 30.0];
    return heights[i] * (lower ? 0.84 : 1);
  }

  void frontBase() {
    final gums =
        Path()
          ..moveTo(30, 64)
          ..cubicTo(26, 9, 67, 3, 180, 12)
          ..cubicTo(293, 3, 334, 9, 330, 64)
          ..cubicTo(345, 113, 333, 178, 286, 200)
          ..cubicTo(232, 221, 128, 221, 74, 200)
          ..cubicTo(27, 178, 15, 113, 30, 64)
          ..close();
    c.drawShadow(gums, const Color(0x70063275), 6, false);
    c.drawPath(
      gums,
      _shade(gums.getBounds(), const [
        Color(0xffffb4b5),
        Color(0xffff758a),
        Color(0xffce325d),
        Color(0xffff879a),
        Color(0xffeb4a72),
      ]),
    );
    c.drawPath(gums, _line(const Color(0xffffc5c7), 2));
    for (final lower in [true, false]) {
      c.save();
      if (lower) {
        c.translate(0, 224);
        c.scale(1, -1);
      }
      final glint =
          Path()
            ..moveTo(53, 32)
            ..quadraticBezierTo(66, 19, 111, 21);
      c.drawPath(glint, _line(const Color(0x60fff7ed), 5));
      _dot(const Offset(121, 21), 2.3, Colors.white54);
      c.restore();
    }
    final opening =
        Path()
          ..moveTo(37, 91)
          ..cubicTo(39, 22, 321, 22, 323, 91)
          ..cubicTo(333, 202, 27, 202, 37, 91);
    c.drawPath(
      opening,
      _shade(opening.getBounds(), const [
        Color(0xff641b44),
        Color(0xff441632),
        Color(0xff9f254d),
      ]),
    );
    c.save();
    c.clipPath(opening);
    final throat =
        Path()
          ..moveTo(128, 73)
          ..quadraticBezierTo(180, 52, 232, 73)
          ..quadraticBezierTo(194, 72, 189, 91)
          ..quadraticBezierTo(179, 108, 171, 91)
          ..quadraticBezierTo(165, 72, 128, 73);
    c.drawPath(throat, Paint()..color = const Color(0xff9e3758));
    const back = Rect.fromLTRB(54, 110, 306, 216);
    c.drawOval(
      back,
      _shade(back, const [Color(0xfffe8b9c), Color(0xffcd375f)]),
    );
    c.drawLine(
      const Offset(180, 117),
      const Offset(180, 136),
      _line(const Color(0xffda5076), 3),
    );
    c.restore();
    for (final lower in [false, true]) {
      for (var index = 0; index < 14; index++) {
        final i = index < 7 ? 6 - index : index - 7;
        final root = _root(index, lower);
        final w = _edges[i + 1] - _edges[i];
        final h = _height(i, lower);
        c.save();
        c.translate(root.dx, root.dy);
        c.scale(1, lower ? -1 : 1);
        _crown(w, h, i);
        c.restore();
      }
    }
  }

  void front() {
    if (pass.action == BrushAction.tongue) return _tongue();
    if (pass.action == BrushAction.floss) return _floss();
    for (final lower in [false, true]) {
      for (var index = 0; index < 14; index++) {
        final i = index < 7 ? 6 - index : index - 7;
        final root = _root(index, lower);
        final w = _edges[i + 1] - _edges[i];
        final h = _height(i, lower);
        final right = index >= 7;
        if (pass.right && !right) continue;
        final onSide = right == pass.right;
        final order = lower ? i : 6 - i;
        final remaining =
            !onSide || lower && !pass.lower
                ? 1.0
                : !lower && pass.lower
                ? 0.0
                : pass.remaining(order, 7);
        final spot = root + Offset(0, (lower ? -1 : 1) * h * 0.32);
        _plaque(spot, w * 0.30, remaining, index + (lower ? 14 : 0));
        if (onSide && lower == pass.lower) {
          _shine(spot + Offset(0, lower ? -9 : 9), order, 7);
        }
      }
    }
    final position = pass.position(7);
    final index = pass.lower ? 6 - position : position;
    final x = pass.right ? 13 - index : index;
    final tip = _along(x, (j) {
      final i = j < 7 ? 6 - j : j - 7;
      return _root(j, pass.lower) +
          Offset(0, _height(i, pass.lower) * (pass.lower ? -0.34 : 0.34));
    }, 14);
    _brush(
      tip + Offset(5 * stroke, 4 * math.sin(phase * 1.2)),
      down: pass.lower,
      mirror: pass.right,
      angle: 0.17,
    );
  }

  Offset _along(double t, Offset Function(int) point, int length) {
    final i = t.floor();
    return Offset.lerp(point(i), point(math.min(i + 1, length - 1)), t - i)!;
  }

  void _crown(double w, double h, int i) {
    c.save();
    c.scale(w / 30, h / 50);
    final tip = i == 2 ? 55.0 : 50.0;
    final tooth =
        Path()
          ..moveTo(-14, 17)
          ..cubicTo(-12, -6, 12, -6, 14, 17)
          ..cubicTo(15, 23, 16, 37, 14, 44)
          ..quadraticBezierTo(13, 49, 7, 49)
          ..quadraticBezierTo(0, tip, -7, 49)
          ..quadraticBezierTo(-13, 49, -14, 44)
          ..cubicTo(-16, 37, -15, 23, -14, 17)
          ..close();
    c.drawPath(tooth, _line(const Color(0x65a7294f), 4));
    c.drawPath(
      tooth,
      _shade(tooth.getBounds(), const [
        Color(0xffb6dbed),
        Color(0xfff5fcff),
        Colors.white,
        Color(0xffd4edfb),
      ], horizontal: true),
    );
    c.drawPath(
      tooth,
      _shade(tooth.getBounds(), const [
        Color(0x4affa794),
        Color(0x00ffffff),
        Color(0x00ffffff),
        Color(0x7769b2da),
      ]),
    );
    c.drawPath(tooth, _line(const Color(0xfffcffff), 1.1));
    c.drawLine(
      const Offset(-8, 17),
      const Offset(-9, 28),
      _line(Colors.white, 2.4),
    );
    c.restore();
  }

  // Occlusal view. The same horseshoe is turned over for the lower jaw.
  static const _centers = [
    Offset(163, 37),
    Offset(132, 43),
    Offset(106, 59),
    Offset(90, 84),
    Offset(82, 112),
    Offset(78, 144),
    Offset(77, 179),
  ];

  Offset _archPoint(int j) {
    final p = _centers[j < 7 ? 6 - j : j - 7];
    return j < 7 ? p : Offset(360 - p.dx, p.dy);
  }

  Offset _inward(int index) {
    final center = _archPoint(index);
    final v = Offset(180, math.max(132, center.dy)) - center;
    return v / v.distance;
  }

  double _archHeight(int i) =>
      const [23.0, 24.0, 28.0, 32.0, 36.0, 40.0, 41.0][i] +
      (pass.action == BrushAction.inside ? 9 : 0);

  void archBase() {
    final gum =
        Path()
          ..moveTo(43, 180)
          ..cubicTo(37, 54, 87, 5, 180, 5)
          ..cubicTo(273, 5, 323, 54, 317, 180)
          ..cubicTo(316, 222, 256, 222, 253, 180)
          ..cubicTo(245, 48, 115, 48, 107, 180)
          ..cubicTo(104, 222, 44, 222, 43, 180)
          ..close();
    c.drawShadow(gum, const Color(0x66082869), 5, false);
    final palate =
        Path()
          ..moveTo(71, 183)
          ..cubicTo(59, -16, 301, -16, 289, 183)
          ..quadraticBezierTo(180, 232, 71, 183);
    c.drawPath(
      palate,
      _shade(palate.getBounds(), const [
        Color(0xffbb295d),
        Color(0xff7a2047),
        Color(0xff561435),
      ]),
    );
    final pad =
        Path()
          ..moveTo(99, 186)
          ..cubicTo(109, 47, 251, 47, 261, 186)
          ..quadraticBezierTo(180, 229, 99, 186);
    c.drawPath(
      pad,
      _shade(pad.getBounds(), const [Color(0xffea5877), Color(0xffbd3868)]),
    );
    c.drawLine(
      const Offset(180, 116),
      const Offset(180, 165),
      _line(const Color(0x55a72051), 3),
    );
    c.drawPath(gum, _shade(gum.getBounds(), _gum));
    c.drawPath(gum, _line(const Color(0xffffbac2), 2));
    for (var j = 0; j < 14; j++) {
      final i = j < 7 ? 6 - j : j - 7;
      final center = _archPoint(j);
      final dir = _inward(j);
      c.save();
      c.translate(center.dx, center.dy);
      c.rotate(dir.direction - math.pi / 2);
      final width = const [33.0, 30.0, 30.0, 28.0, 31.0, 33.0, 35.0][i];
      final height = _archHeight(i);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: width - 1,
        height: height,
      );
      final tooth = RRect.fromRectAndRadius(rect, const Radius.circular(10));
      c.drawRRect(tooth, _line(const Color(0x769d345c), 3));
      c.drawRRect(tooth, _shade(rect, _ivory));
      c.drawRRect(tooth, _line(Colors.white, 1.2));
      if (i >= 3) {
        for (final x in [-1, 1]) {
          for (final y in [-1, 1]) {
            final p = Offset(x * width * .21, y * height * .2);
            _dot(p, width * .21, const Color(0xffd2eafa));
            _dot(p - const Offset(0, 1), width * .19, Colors.white);
          }
        }
        final groove =
            Path()
              ..moveTo(-7, -3)
              ..lineTo(0, 0)
              ..lineTo(7, -3)
              ..moveTo(0, 0)
              ..lineTo(1, 4)
              ..lineTo(-3, 7);
        c.drawPath(groove, _line(const Color(0xffa5cde9), 1.6));
      } else {
        c.drawLine(
          const Offset(-9, -5),
          const Offset(9, -5),
          _line(const Color(0xffc9e1f4), 2),
        );
      }
      c.restore();
    }
  }

  void arch() {
    final inside = pass.action == BrushAction.inside;
    for (var j = 0; j < 14; j++) {
      final i = j < 7 ? 6 - j : j - 7;
      final center = _archPoint(j);
      if (inside) {
        _plaque(
          center + _inward(j) * (_archHeight(i) / 2 - 4),
          6,
          pass.remaining(j, 14),
          j,
        );
        _shine(center, j, 14);
      } else if (i >= 3 && (j >= 7 || !pass.right)) {
        final amount = j >= 7 && !pass.right ? 1.0 : pass.remaining(6 - i, 4);
        _plaque(center, 7, amount, j);
        if (pass.right == (j >= 7)) _shine(center, 6 - i, 4);
      }
    }
    if (inside) {
      final pos = pass.position(14);
      final dir = _along(pos, _inward, 14);
      final tip = _along(
        pos,
        (i) => _archPoint(i) + _inward(i) * (i >= 4 && i <= 9 ? 13 : 18),
        14,
      );
      // Rotate the long axis upright for the backs of the front teeth.
      final vertical = (1 - (pos - 6.5).abs() / 2.8).clamp(0.0, 1.0);
      final travel =
          dir * vertical * 6 * stroke +
          Offset(-dir.dy, dir.dx) * (1 - vertical) * 5 * stroke;
      _brush(
        tip + travel,
        angle: dir.direction - math.pi / 2,
        upright: vertical,
        mirror: pos > 6.5,
      );
    } else {
      final pos = pass.position(4);
      final tip = _along(pos, (i) => _archPoint(pass.right ? 13 - i : i), 4);
      _brush(tip + Offset(0, 8 * stroke), angle: -0.22, mirror: pass.right);
    }
  }

  void _tongue() {
    final tongue =
        Path()
          ..moveTo(115, 128)
          ..cubicTo(126, 99, 234, 99, 245, 128)
          ..cubicTo(263, 241, 97, 241, 115, 128);
    c.drawShadow(tongue, const Color(0x771c1230), 4, false);
    c.drawPath(
      tongue,
      _shade(tongue.getBounds(), const [
        Color(0xffd4416d),
        Color(0xffff7c93),
        Color(0xffffa3ae),
      ]),
    );
    c.drawPath(tongue, _line(const Color(0xffee6583), 2));
    c.drawLine(
      const Offset(180, 119),
      const Offset(180, 175),
      _line(const Color(0x77cb3458), 3),
    );
    for (var i = 0; i < 24; i++) {
      _dot(
        Offset(139 + (i % 6) * 16, 133 + (i ~/ 6) * 13),
        1.8,
        const Color(0x77fff1e8),
      );
    }
    final t = math.min(5.999, pass.fraction * 6);
    final sweep = t % 1;
    final x = 147.0 + 33 * (t.floor() % 3);
    final lift = math.max(0.0, (sweep - 0.74) / 0.26);
    final next = 147.0 + 33 * ((t.floor() + 1) % 3);
    final mix = Curves.easeInOut.transform(lift.clamp(0.0, 1.0));
    _brush(
      Offset(
        x + (next - x) * mix,
        124 + 61 * (math.min(1.0, sweep / 0.74) - mix),
      ),
      angle: -0.12,
      down: true,
      lift: math.sin(lift * math.pi) * 16,
    );
  }

  void _floss() {
    final pos = pass.position(13);
    final at = _along(
      pos,
      (i) => (_root(i, pass.lower) + _root(i + 1, pass.lower)) / 2,
      13,
    );
    final sign = pass.lower ? -1.0 : 1.0;
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(1, sign);
    final travel = math.sin((pos % 1) * math.pi);
    final y = 25 + 10 * stroke + 35 * travel;
    final thread =
        Path()
          ..moveTo(-45, 64)
          ..cubicTo(-16, 67, -2, 54, -1, y)
          ..quadraticBezierTo(6, y - 7, 13, y)
          ..quadraticBezierTo(24, 66, 45, 64);
    c.drawPath(thread, _line(const Color(0xff653ba3), 4));
    c.drawPath(thread, _line(const Color(0xffc9fffd), 2.5));
    for (final x in [-45.0, 45.0]) {
      _dot(Offset(x, 64), 9, const Color(0xff985cf0));
      _dot(Offset(x - 1, 62), 6, const Color(0xffdecaff));
    }
    c.restore();
  }

  void _shine(Offset at, int order, int count) {
    if (reduced) return;
    final elapsed = pass.fraction * count - order - .67;
    if (elapsed <= 0 || elapsed >= .83) return;
    final r = 7 * math.sin(math.pi * elapsed / .83);
    c.save();
    c.translate(at.dx, at.dy);
    final path =
        Path()
          ..moveTo(0, -r * 1.5)
          ..quadraticBezierTo(0, 0, r, 0)
          ..quadraticBezierTo(0, 0, 0, r * 1.5)
          ..quadraticBezierTo(0, 0, -r, 0)
          ..quadraticBezierTo(0, 0, 0, -r * 1.5);
    c.drawPath(path, _line(const Color(0xff6ed9f7), 1.7));
    c.drawPath(path, Paint()..color = Colors.white);
    c.restore();
  }

  void _plaque(Offset at, double size, double amount, int index) {
    if (amount <= 0) return;
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(size * math.sqrt(amount));
    final blob =
        Path()
          ..moveTo(-1, 0)
          ..cubicTo(-1.18, -.54, -.74, -.89, -.38, -.71)
          ..cubicTo(-.25, -1.31, .65, -1.18, .72, -.62)
          ..cubicTo(1.3, -.45, 1.1, .58, .71, .58)
          ..quadraticBezierTo(.16, 1.12, -.24, .62)
          ..quadraticBezierTo(-1.18, .92, -1, 0);
    c.drawPath(
      blob,
      _shade(const Rect.fromLTRB(-1, -1, 1, 1), const [
        Color(0xffffeb88),
        Color(0xffffc751),
        Color(0xffef9b36),
      ]),
    );
    _dot(const Offset(-.45, -.42), .17, Colors.white70);
    if (index % 3 == 0 && size > 5) {
      for (final s in [-1, 1]) {
        _dot(Offset(s * .39, -.1), .135, const Color(0xff7d451f));
      }
      c.drawArc(
        const Rect.fromLTRB(-.2, 0, .2, .35),
        0,
        math.pi,
        false,
        _line(const Color(0xff7d451f), .1),
      );
    }
    c.restore();
  }

  // Local zero is the bristle contact point, not the middle of the handle.
  void _brush(
    Offset tip, {
    bool down = false,
    bool mirror = false,
    double angle = 0.09,
    double? upright,
    double lift = 0,
  }) {
    c.save();
    c.translate(tip.dx, tip.dy);
    c.scale(mirror && upright == null ? -1 : 1, down ? -1 : 1);
    c.rotate(angle);
    c.translate(0, lift);
    final vertical = upright ?? 0;
    final length = 18 - vertical * 6;
    final half = 21 - vertical * 11;
    final lean = (upright == null && lift == 0 ? 4.0 : 0.0) + 2.5 * stroke;
    final head = Rect.fromLTRB(-half - 3, length - 2, half + 3, length + 11);
    if (upright == null) {
      c.save();
      c.translate(0, length + 4);
      _handle();
      c.restore();
    }
    // Individual tufts flex slightly where they meet the enamel.
    for (var i = 0; i < 10; i++) {
      final x = -half + half * 2 * i / 10;
      final width = half / 5;
      final dy = 1.2 * math.cos(i * 1.45 + phase * 1.6);
      final tuft =
          Path()
            ..moveTo(x, length)
            ..lineTo(x + lean, dy)
            ..quadraticBezierTo(
              x + lean + width / 2,
              dy - 2,
              x + lean + width - .25,
              dy,
            )
            ..lineTo(x + width - .2, length)
            ..close();
      c.drawPath(
        tuft,
        _shade(
          Rect.fromLTRB(x, 0, x + width, length),
          i % 3 == 0
              ? const [Color(0xffedfaff), Color(0xff46d7ff), Color(0xff147ab3)]
              : const [Colors.white, Color(0xff9ef5eb), Color(0xff13a6b1)],
        ),
      );
      c.drawLine(
        Offset(x + lean + 1, dy + 1),
        Offset(x + 1, length),
        _line(Colors.white60, .65),
      );
    }
    if (upright != null) {
      c.save();
      c.translate(0, length + 5);
      c.rotate(math.pi / 2 - angle + (tip.dx - 180) / 260);
      _handle();
      c.restore();
    }
    final back = RRect.fromRectAndRadius(
      head.expandToInclude(Rect.fromLTWH(-7, length + 5, 14, vertical * 19)),
      const Radius.circular(8),
    );
    c.drawRRect(back, _line(const Color(0xff00787e), 2.6));
    c.drawRRect(back, _shade(back.outerRect, _mint));
    c.drawLine(
      Offset(-half + 3, length + 1),
      Offset(half - 3, length + 1),
      _line(Colors.white70, 2),
    );
    if (lift == 0) {
      for (var i = 0; i < 9; i++) {
        final t = (i * .41 + time * 1.5) % 1;
        final x = (i - 4) * half / 4;
        final p = Offset(x + math.sin(phase + i) * 1.8, -3 * t);
        _dot(p, 2.6 + 1.9 * math.sin(t * math.pi), const Color(0xd6f0ffff));
        _dot(p - const Offset(1, 1), 1, Colors.white);
      }
      if (!reduced) {
        for (var i = 0; i < 5; i++) {
          final t = (time * 1.2 + i * .21) % 1;
          final side = i.isOdd ? 1 : -1;
          final p = Offset(side * (half + 12 * t), -19 * t);
          final r = math.sin(t * math.pi) * (2 + i % 3);
          c.drawCircle(p, r, _line(Colors.white70, 1));
          _dot(p, r * .66, const Color(0x8898f8ff));
        }
        for (final s in [-1, 1]) {
          final t = (time * 1.3 + s * .25) % 1;
          final x = s * (half + 8.0);
          final y = 7 - 15 * t;
          final r = 5 * math.sin(t * math.pi);
          final star =
              Path()
                ..moveTo(x, y - r * 1.4)
                ..quadraticBezierTo(x, y, x + r, y)
                ..quadraticBezierTo(x, y, x, y + r * 1.4)
                ..quadraticBezierTo(x, y, x - r, y)
                ..quadraticBezierTo(x, y, x, y - r * 1.4);
          c.drawPath(star, Paint()..color = const Color(0xfffff6b6));
        }
      }
    }
    c.restore();
  }

  void _handle() {
    final path =
        Path()
          ..moveTo(0, -5)
          ..lineTo(47, -5)
          ..cubicTo(80, -5, 91, -12, 136, -12)
          ..lineTo(338, -12)
          ..lineTo(338, 12)
          ..lineTo(136, 12)
          ..cubicTo(91, 12, 80, 5, 47, 5)
          ..lineTo(0, 5)
          ..close();
    c.drawPath(path, _line(const Color(0xff007e82), 2));
    c.drawPath(path, _shade(path.getBounds(), _mint));
    c.drawRRect(
      RRect.fromLTRBR(91, -6, 265, 7, const Radius.circular(7)),
      Paint()..color = const Color(0xff087f97),
    );
    for (var i = 0; i < 7; i++) {
      final x = 105 + i * 8.0;
      c.drawLine(
        Offset(x, -3),
        Offset(x - 2, 4),
        _line(const Color(0xff38d1d7), 2.6),
      );
    }
    c.drawLine(
      const Offset(29, -2),
      const Offset(62, -2),
      _line(Colors.white70, 1.6),
    );
  }
}
