import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../ads/family_banner.dart';

import '../../l10n/localization_service.dart';
import 'enamel.dart';
import 'wash_effects.dart';

enum Paste {
  mint(Color(0xff00c6b3)),
  berry(Color(0xffff4c91)),
  grape(Color(0xff9355f7)),
  orange(Color(0xffff912e));

  const Paste(this.color);
  final Color color;
}

Paint _shade(Rect r, List<Color> colors, {bool vertical = false}) =>
    Paint()
      ..shader = LinearGradient(
        begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
        end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
        colors: colors,
      ).createShader(r);

void _box(
  Canvas c,
  Rect r,
  double radius,
  List<Color> colors, {
  bool vertical = false,
}) {
  c.drawRRect(
    RRect.fromRectAndRadius(r, Radius.circular(radius)),
    _shade(r, colors, vertical: vertical),
  );
}

class PasteCabinet extends StatefulWidget {
  const PasteCabinet({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final Paste? selected;
  final ValueChanged<Paste>? onSelect;

  @override
  State<PasteCabinet> createState() => _PasteCabinetState();
}

class _PasteCabinetState extends State<PasteCabinet> {
  bool _open = false;

  Future<void> _openCabinet() async {
    if (_open) return;
    setState(() => _open = true);
    // Keep the existing locked cabinet hint until brushing is available.
    if (widget.onSelect == null) return;
    final paste = await showDialog<Paste>(
      context: context,
      barrierColor: const Color(0x99203958),
      builder:
          (_) => PickerWithBanner(
            placement: AdPlacement.toothpaste,
            child: _PastePicker(selected: widget.selected),
          ),
    );
    if (!mounted) return;
    _close();
    if (paste != null) widget.onSelect?.call(paste);
  }

  void _close() {
    if (_open) setState(() => _open = false);
  }

  void _pick(Paste paste) {
    _close();
    if (widget.onSelect == null) {
      if (widget.selected == null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(context.tr('wash_locked'))));
      }
      return;
    }
    widget.onSelect!(paste);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TapRegion(
      onTapOutside: (_) => _close(),
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            const CustomPaint(painter: _Shelf()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  for (int row = 0; row < 2; row++)
                    Expanded(
                      child: Row(
                        children: [
                          for (final paste in Paste.values
                              .skip(row * 2)
                              .take(2))
                            Expanded(child: _tube(context, paste, reduced)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            IgnorePointer(
              ignoring: _open,
              child: Semantics(
                button: true,
                label: context.tr('paste_cabinet'),
                child: GestureDetector(
                  key: const ValueKey('paste-cabinet-door'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _openCabinet,
                  child: TweenAnimationBuilder<double>(
                    duration: Duration(milliseconds: reduced ? 0 : 380),
                    curve: Curves.easeInOutCubic,
                    tween: Tween(end: _open ? 1 : 0),
                    builder:
                        (_, value, _) => Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final left in [true, false])
                              Expanded(
                                child: Transform(
                                  alignment:
                                      left
                                          ? Alignment.centerLeft
                                          : Alignment.centerRight,
                                  transform:
                                      Matrix4.identity()
                                        ..setEntry(3, 2, .0017)
                                        ..rotateY(
                                          (left ? -1 : 1) * value * 1.53,
                                        ),
                                  child: CustomPaint(painter: _GlassDoor(left)),
                                ),
                              ),
                          ],
                        ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tube(BuildContext context, Paste paste, bool reduced) {
    final selected = widget.selected == paste;
    final tube = Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 5),
      child: FittedBox(
        child: SizedBox(
          width: 45,
          height: 89,
          child: AnimatedScale(
            duration: Duration(milliseconds: reduced ? 0 : 180),
            curve: Curves.easeOutBack,
            scale: selected ? 1 : .9,
            alignment: Alignment.bottomCenter,
            child: CustomPaint(painter: _Tube(paste, selected)),
          ),
        ),
      ),
    );
    if (!_open || widget.onSelect != null) return tube;
    return Semantics(
      label: context.tr('paste_${paste.name}'),
      button: true,
      selected: selected,
      child: GestureDetector(
        key: ValueKey('paste-${paste.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _pick(paste),
        child: SizedBox.expand(child: tube),
      ),
    );
  }
}

class _PastePicker extends StatelessWidget {
  const _PastePicker({required this.selected});
  final Paste? selected;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: const Color(0xfff5fcff),
    insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    clipBehavior: Clip.antiAlias,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 390),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ColoredBox(
            color: const Color(0xff086b92),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 4, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('choose_paste'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const CloseButton(color: Colors.white),
                ],
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  for (var i = 0; i < Paste.values.length; i += 2)
                    TableRow(
                      children: [
                        for (final paste in Paste.values.skip(i).take(2))
                          _tile(context, paste),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _tile(BuildContext context, Paste paste) {
    final active = selected == paste;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Semantics(
        selected: active,
        button: true,
        child: Material(
          clipBehavior: Clip.antiAlias,
          color: Color.alphaBlend(
            paste.color.withValues(alpha: .11),
            Colors.white,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: paste.color.withValues(alpha: active ? 1 : .25),
              width: 2,
            ),
          ),
          child: InkWell(
            key: ValueKey('paste-${paste.name}'),
            onTap: () {
              if (!active) PickerWithBanner.of(context).onTap(context)();
              Navigator.of(context).pop(paste);
            },
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.topRight,
                    children: [
                      Center(
                        child: CustomPaint(
                          size: const Size(45, 89),
                          painter: _Tube(paste, active),
                        ),
                      ),
                      if (active)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xff086b92),
                          size: 20,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectionLabel(
                    enabled: !active,
                    child: Text(
                      context.tr('paste_${paste.name}'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xff21385b),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassDoor extends CustomPainter {
  const _GlassDoor(this.left);
  final bool left;

  @override
  void paint(Canvas c, Size size) {
    final rect = (Offset.zero & size).deflate(1.5);
    final frame = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.circular(left ? 9 : 2),
      bottomLeft: Radius.circular(left ? 9 : 2),
      topRight: Radius.circular(left ? 2 : 9),
      bottomRight: Radius.circular(left ? 2 : 9),
    );
    c.drawRRect(
      frame,
      _shade(rect, const [
        Color(0x6692e5ff),
        Color(0x22ffffff),
        Color(0x4486d3ff),
      ]),
    );
    c.save();
    c.clipRRect(frame);
    final p = Paint()..style = PaintingStyle.stroke;
    for (final top in [.32, .78]) {
      final y = size.height * top;
      for (final shift in [0.0, 7.0]) {
        c.drawLine(
          Offset(0, y + shift),
          Offset(size.width, y + shift - size.width * .8),
          p
            ..strokeWidth = (shift == 0 ? 6 : 2)
            ..color = Colors.white38,
        );
      }
    }
    c.restore();
    c.drawRRect(
      frame,
      p
        ..color = const Color(0xff397fa1)
        ..strokeWidth = 3,
    );
    c.drawRRect(
      frame.deflate(1),
      p
        ..color = const Color(0xffe3fbff)
        ..strokeWidth = 2,
    );
    final handle = Rect.fromCenter(
      center: Offset(left ? rect.right - 5 : rect.left + 5, size.height / 2),
      width: 5.5,
      height: 20,
    );
    _box(c, handle.shift(const Offset(0, 1.5)), 3, const [
      Color(0xff8b5646),
      Color(0xffa97650),
    ]);
    _box(c, handle, 3, const [
      Color(0xffffed96),
      Colors.white,
      Color(0xffffac41),
    ]);
  }

  @override
  bool shouldRepaint(_GlassDoor old) => old.left != left;
}

class _Shelf extends CustomPainter {
  const _Shelf();

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 98, size.height / 213);
    _box(c, const Rect.fromLTWH(0, 5, 98, 207), 15, const [
      Color(0xfffaffff),
      Color(0xff8ecee3),
    ]);
    for (final y in [12.0, 108.0]) {
      _box(c, Rect.fromLTWH(6, y, 86, 93), 10, const [
        Color(0xff5496b6),
        Color(0xffc4f4f8),
      ], vertical: true);
    }
    for (final y in [4.0, 103.0, 199.0]) {
      _box(c, Rect.fromLTWH(0, y, 98, 12), 6, const [
        Color(0xfffff4bf),
        Color(0xffffbc73),
        Color(0xffd78556),
      ], vertical: true);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Shelf old) => false;
}

class _Tube extends CustomPainter {
  const _Tube(this.paste, this.selected);
  final Paste paste;
  final bool selected;

  @override
  void paint(Canvas c, Size size) {
    final color = paste.color;
    final light = Color.lerp(color, Colors.white, .6)!;
    final dark = Color.lerp(color, const Color(0xff182864), .35)!;
    final p = Paint();
    c.drawOval(
      const Rect.fromLTWH(6, 82, 34, 7),
      p..color = const Color(0x40345981),
    );
    final tube =
        Path()
          ..moveTo(4, 10)
          ..lineTo(41, 10)
          ..lineTo(36, 69)
          ..quadraticBezierTo(35, 78, 29, 78)
          ..lineTo(16, 78)
          ..quadraticBezierTo(10, 78, 9, 69)
          ..close();
    c.drawShadow(tube, const Color(0xff183a71), 3, false);
    if (selected) {
      c.drawPath(
        tube,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
    }
    c.drawPath(
      tube,
      _shade(tube.getBounds(), const [
        Color(0xffc4e6ff),
        Colors.white,
        Colors.white,
        Color(0xffa4cbe5),
      ]),
    );
    c.save();
    c.clipPath(tube);
    c.drawPath(
      Path()
        ..moveTo(0, 22)
        ..quadraticBezierTo(26, 32, 46, 17)
        ..lineTo(45, 55)
        ..quadraticBezierTo(30, 65, 2, 60)
        ..close(),
      _shade(tube.getBounds(), [color, light, color, dark]),
    );
    c.drawCircle(const Offset(22, 43), 11, p..color = Colors.white);
    c.save();
    c.translate(22, 43);
    switch (paste) {
      case Paste.mint:
        c.drawPath(
          Path()
            ..moveTo(-6, 7)
            ..quadraticBezierTo(-11, -4, 6, -8)
            ..quadraticBezierTo(10, 5, -6, 7),
          p..color = color,
        );
        c.drawLine(
          const Offset(-6, 7),
          const Offset(3, -3),
          p
            ..color = Colors.white
            ..strokeWidth = 1.6,
        );
      case Paste.berry:
        c.drawPath(
          Path()
            ..moveTo(0, 8)
            ..cubicTo(-14, -1, -6, -10, 0, -5)
            ..cubicTo(6, -10, 14, -1, 0, 8),
          p..color = color,
        );
      case Paste.grape:
        for (final pt in const [Offset(-4, -3), Offset(4, -3), Offset(0, 4)]) {
          c.drawCircle(pt, 4, p..color = color);
        }
      case Paste.orange:
        c.drawCircle(Offset.zero, 7, p..color = color);
        for (int i = 0; i < 6; i++) {
          c.drawLine(
            Offset.zero,
            Offset.fromDirection(i * math.pi / 3, 7),
            p
              ..color = Colors.white
              ..strokeWidth = 1,
          );
        }
    }
    c.restore();
    c.restore();
    _box(c, const Rect.fromLTWH(3, 8, 39, 6), 2, [light, color, dark]);
    _box(c, const Rect.fromLTWH(12, 75, 21, 13), 3, [
      color,
      light,
      color,
      dark,
    ]);
    for (int i = 0; i < 5; i++) {
      c.drawLine(
        Offset(15 + 3.5 * i, 77),
        Offset(15 + 3.5 * i, 85),
        p
          ..color = Colors.white38
          ..strokeWidth = 1,
      );
    }
    if (selected) {
      c.drawCircle(const Offset(35, 13), 11, p..color = Colors.white);
      c.drawCircle(const Offset(35, 13), 9, p..color = dark);
      c.drawPath(
        Path()
          ..moveTo(31, 13)
          ..lineTo(34, 16)
          ..lineTo(39, 10),
        p
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(_Tube old) =>
      old.selected != selected || old.paste != paste;
}

class BrushCup extends StatelessWidget {
  const BrushCup({
    super.key,
    required this.clock,
    required this.lifted,
    required this.paste,
  });
  final Animation<double> clock;
  final bool lifted;
  final Paste? paste;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<Color?>(
    duration: Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 220,
    ),
    tween: ColorTween(end: paste?.color ?? Colors.transparent),
    builder:
        (_, color, _) => RepaintBoundary(
          child: CustomPaint(
            painter: _Cup(clock, lifted, paste == null ? null : color),
          ),
        ),
  );
}

class _Cup extends CustomPainter {
  _Cup(this.clock, this.lifted, this.paste) : super(repaint: clock);
  final Animation<double> clock;
  final bool lifted;
  final Color? paste;

  @override
  void paint(Canvas c, Size size) {
    final p = Paint();
    _box(c, const Rect.fromLTWH(12, 184, 100, 80), 13, const [
      Color(0xffa2cced),
      Color(0xff559fc1),
    ], vertical: true);
    _box(c, const Rect.fromLTWH(18, 199, 77, 57), 9, const [
      Colors.white,
      Color(0xffb8edfa),
    ], vertical: true);
    c.drawCircle(const Offset(53, 225), 6, p..color = const Color(0xffeda55c));
    _box(c, const Rect.fromLTWH(2, 178, 115, 15), 7, const [
      Color(0xfffff4bf),
      Color(0xffffbc73),
      Color(0xffd78556),
    ], vertical: true);
    c.drawOval(
      const Rect.fromLTWH(8, 169, 84, 12),
      p..color = const Color(0x33294384),
    );
    const rim = Rect.fromLTWH(10, 100, 78, 24);
    c.drawOval(rim, p..color = Colors.white);
    c.drawOval(
      rim.deflate(4),
      _shade(rim, const [Color(0xff187bb3), Color(0xff51c3dc)]),
    );
    if (!lifted) {
      final bob = math.sin(clock.value * math.pi * 2);
      c.save();
      c.translate(41, 48 + 2 * bob);
      c.rotate(1.38 + .038 * bob);
      c.scale(.72);
      WashEffects.drawBrush(c, paste: paste);
      c.restore();
      if (paste != null) {
        sparkle(c, const Offset(77, 24), 8 + 2 * bob, Colors.white);
      }
    }
    final mug =
        Path()
          ..moveTo(10, 111)
          ..quadraticBezierTo(49, 131, 88, 111)
          ..lineTo(81, 164)
          ..quadraticBezierTo(79, 181, 49, 179)
          ..quadraticBezierTo(18, 181, 17, 164)
          ..close();
    c.drawPath(
      mug,
      _shade(mug.getBounds(), const [
        Color(0xff27bed0),
        Color(0xff9ffff5),
        Color(0xff39dfd2),
        Color(0xff1395b8),
      ]),
    );
    c.drawPath(
      Path()
        ..moveTo(11, 111)
        ..quadraticBezierTo(49, 131, 87, 111),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    for (final x in [34.0, 64.0]) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x, 143), width: 8, height: 11),
        p..color = const Color(0xff15456a),
      );
      c.drawCircle(Offset(x - 1, 141), 1.6, p..color = Colors.white);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(x + (x < 49 ? -5 : 5), 151),
          width: 10,
          height: 5,
        ),
        p..color = const Color(0xffff9eae),
      );
    }
    c.drawPath(
      Path()
        ..moveTo(43, 149)
        ..quadraticBezierTo(49, 157, 55, 149),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3
        ..color = const Color(0xff15456a),
    );
  }

  @override
  bool shouldRepaint(_Cup old) =>
      old.paste != paste || old.lifted != lifted || old.clock != clock;
}
