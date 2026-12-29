import 'room_art.dart';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../service/tooth_rewards.dart';
import '../../l10n/localization_service.dart';

part 'fridge_interior.dart';

const _ink = Color(0xff27385c);
const _mint = Color(0xff06786e);
const _pink = Color(0xfff04774);

class FridgePreview extends StatelessWidget {
  const FridgePreview({super.key, required this.peek});
  final Animation<double> peek;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: peek,
    child: const CustomPaint(painter: FridgeArt(frontOnly: true)),
    builder:
        (_, door) => Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            const CustomPaint(painter: FridgeArt()),
            if (peek.value > 0) ...[
              Positioned.fill(
                left: 2,
                top: 2,
                right: 7,
                bottom: 18,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: CustomPaint(
                    painter: const _FridgeCavity(),
                    child: Column(
                      children: [
                        const SizedBox(height: 15),
                        for (final group in FoodGroup.values)
                          Expanded(
                            child: CustomPaint(
                              painter: const _GlassShelf(),
                              child: Row(
                                children: [
                                  for (final food in group.items)
                                    Expanded(
                                      child: Center(
                                        child: AspectRatio(
                                          aspectRatio: 1,
                                          child: CustomPaint(
                                            painter: FruitArt(food),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                left: 2,
                top: 2,
                right: 7,
                bottom: 18,
                child: Transform(
                  alignment: Alignment.centerLeft,
                  transform:
                      Matrix4.identity()
                        ..setEntry(3, 2, -.0015)
                        ..rotateY(-1.48 * peek.value),
                  child: door,
                ),
              ),
            ],
          ],
        ),
  );
}

/// The fridge sits behind the character. Its hit area is in front of the
/// transparent edge of the tooth sprite, so the entire door can be tapped.
class FridgeArt extends CustomPainter {
  const FridgeArt({this.frontOnly = false});
  final bool frontOnly;
  @override
  bool shouldRepaint(FridgeArt oldDelegate) =>
      oldDelegate.frontOnly != frontOnly;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    if (frontOnly) {
      c.scale(size.width / 94, size.height / 190);
      c.translate(-2, -2);
    } else {
      c.scale(size.width / 104, size.height / 212);
    }
    Paint paint(int v) => Paint()..color = Color(v);
    void pill(Rect r, double radius, int color) => c.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(radius)),
      paint(color),
    );
    void door(Rect r, double radius) {
      final panel = RRect.fromRectAndRadius(r, Radius.circular(radius));
      c.drawRRect(
        panel,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0xff71dcce),
              Color(0xffbcfff1),
              Color(0xff86efdf),
              Color(0xff41caba),
            ],
            stops: [0, .12, .65, 1],
          ).createShader(r),
      );
      c.drawRRect(
        panel.deflate(2),
        paint(0x7affffff)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7,
      );
    }

    void handle(double top) {
      pill(Rect.fromLTWH(77, top + 2, 11, 34), 6, 0x3709516c);
      final r = Rect.fromLTWH(76, top, 10, 32);
      c.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(6)),
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0xffaacdd7),
              Colors.white,
              Color(0xffe5f3fc),
              Color(0xff699bb8),
            ],
          ).createShader(r),
      );
    }

    if (!frontOnly) {
      c.drawOval(
        const Rect.fromLTWH(0, 194, 104, 16),
        paint(0x50344471)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      for (final x in [12.0, 73.0]) {
        pill(Rect.fromLTWH(x, 186, 16, 18), 5, 0xff346a83);
      }
      pill(const Rect.fromLTWH(3, 7, 99, 189), 19, 0xff167e88);
      pill(const Rect.fromLTWH(3, 3, 99, 187), 18, 0xff37abac);
    } else {
      pill(const Rect.fromLTWH(2, 2, 94, 190), 15, 0xff209a9d);
    }
    door(const Rect.fromLTWH(2, 2, 94, 81), 16);
    door(const Rect.fromLTWH(2, 87, 94, 105), 14);
    handle(43);
    handle(99);
    pill(const Rect.fromLTWH(15, 9, 35, 4), 2, 0xb5ffffff);
    for (final x in [27.0, 67.0]) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x, 36), width: 9, height: 12),
        paint(0xff194761),
      );
      c.drawCircle(Offset(x - 1.2, 33.5), 1.8, paint(0xffffffff));
      c.drawOval(
        Rect.fromCenter(
          center: Offset(x == 27 ? 23 : 69, 46),
          width: 12,
          height: 6,
        ),
        paint(0xffff97ac),
      );
    }
    c.drawArc(
      const Rect.fromLTWH(40, 34, 14, 11),
      0,
      math.pi,
      false,
      paint(0xff19506a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    c.save();
    c.translate(41, 134);
    c.rotate(-.14);
    pill(const Rect.fromLTWH(-20, -23, 42, 50), 5, 0x33134e64);
    pill(const Rect.fromLTWH(-21, -26, 42, 50), 5, 0xfffff8dc);
    c.drawPath(
      Path()
        ..moveTo(0, 10)
        ..cubicTo(-29, -8, -6, -19, 0, -8)
        ..cubicTo(6, -19, 29, -8, 0, 10),
      paint(0xffff5771),
    );
    pill(const Rect.fromLTWH(-12, 14, 24, 3), 2, 0xffffc383);
    c.drawCircle(const Offset(0, -25), 6, paint(0xffef8c32));
    c.drawCircle(const Offset(0, -27), 5, paint(0xffffd244));
    c.drawCircle(const Offset(-1, -29), 1.6, paint(0xffffffff));
    c.restore();
    c.restore();
  }
}

class AddSnack extends StatelessWidget {
  const AddSnack({super.key, required this.onTap, required this.clock});
  final VoidCallback onTap;
  final Animation<double> clock;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: clock,
    builder:
        (_, child) => Transform.translate(
          offset: Offset(0, 3 * math.sin(clock.value * 4 * math.pi)),
          child: child,
        ),
    child: Tooltip(
      message: context.tr('food_add'),
      child: Semantics(
        button: true,
        child: GestureDetector(
          key: const ValueKey('plate-add'),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xff68e9bd), Color(0xff02bd99)],
              ),
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x45a4593a),
                  offset: Offset(0, 9),
                  blurRadius: 8,
                ),
                BoxShadow(color: Color(0xff098e82), offset: Offset(0, 4)),
              ],
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 48),
          ),
        ),
      ),
    ),
  );
}

class MealStatus extends StatelessWidget {
  const MealStatus({
    super.key,
    required this.health,
    required this.hint,
    required this.open,
  });
  final int health;
  final String hint;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(Icons.favorite_rounded, color: _pink, size: 23),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                context.tr('food_health'),
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
            Text(
              '$health%',
              style: const TextStyle(
                color: _mint,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(end: health / 100),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 950),
          curve: const Interval(.32, 1, curve: Curves.easeOutCubic),
          builder:
              (_, value, _) => Semantics(
                label: context.tr('food_health'),
                value: '$health%',
                child: Container(
                  width: double.infinity,
                  height: 16,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: const Color(0xffe4ecf6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: value,
                    child: DecoratedBox(
                      key: const ValueKey('health-fill'),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: const LinearGradient(
                          colors: [Color(0xff06b999), Color(0xff68e49e)],
                        ),
                      ),
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(6, 2, 6, 7),
                        decoration: BoxDecoration(
                          color: Colors.white38,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                hint,
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: math.min(210, MediaQuery.sizeOf(context).width * .46),
              ),
              child: FilledButton.icon(
                key: const ValueKey('fridge-button'),
                style: FilledButton.styleFrom(
                  backgroundColor: _mint,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                ),
                onPressed: open,
                icon: const Icon(Icons.kitchen_rounded, size: 20),
                label: Text(
                  context.tr('food_fridge'),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class FoodFridge extends StatefulWidget {
  const FoodFridge({super.key, required this.entrance});
  final Animation<double> entrance;

  @override
  State<FoodFridge> createState() => _FoodFridgeState();
}

class _FoodFridgeState extends State<FoodFridge>
    with SingleTickerProviderStateMixin {
  late final _changes = ToothRewards.changes;
  late final _pull = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );
  bool _saving = false;
  bool _failed = false;
  bool _closing = false;
  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  void _close() {
    if (_closing || ModalRoute.of(context)?.isCurrent != true) return;
    _closing = true;
    Navigator.pop(context);
  }

  void _release(DragEndDetails details) {
    if (_pull.value > .42 || (details.primaryVelocity ?? 0) > 420) {
      _close();
    } else {
      _pull.animateBack(0, curve: Curves.easeOutCubic);
    }
  }

  Future<void> _buy(Treat food) async {
    if (_saving ||
        _closing ||
        _pull.value > .05 ||
        widget.entrance.status != AnimationStatus.completed) {
      return;
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      final added = await ToothRewards.buyTreat(food);
      if (added && mounted && !_reduced) HapticFeedback.selectionClick();
    } catch (_) {
      _failed = true;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _close,
          child: FadeTransition(
            opacity: widget.entrance,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: const ColoredBox(color: Color(0x10285679)),
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final w = math.min(440.0, box.maxWidth);
              final h = math
                  .min(w * 1.56, (box.maxHeight - 88) / 1.13)
                  .clamp(406.0, 620.0);
              return Center(
                child: SingleChildScrollView(
                  physics:
                      box.maxHeight < h + 70
                          ? null
                          : const NeverScrollableScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _cabinet(w, h),
                      const SizedBox(height: 16),
                      FadeTransition(
                        opacity: widget.entrance,
                        child: FilledButton.icon(
                          key: const ValueKey('plate-done'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: _mint,
                            minimumSize: Size(w * .63, 50),
                            maximumSize: Size(w * .93, double.infinity),
                          ),
                          onPressed: _close,
                          icon: const Icon(Icons.kitchen_rounded),
                          label: Text(
                            context.tr('food_table'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _cabinet(double w, double h) {
    final width = w * .80;
    // Leave room on the left for the inside of the door after it swings open.
    final inset = w * .17;
    return GestureDetector(
      key: const ValueKey('fridge-cabinet'),
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) {
        if (!_closing) _pull.value += d.delta.dx / (width * .85);
      },
      onHorizontalDragEnd: _release,
      onHorizontalDragCancel: () => _pull.animateBack(0),
      child: SizedBox(
        width: w,
        height: h,
        child: AnimatedBuilder(
          animation: Listenable.merge([widget.entrance, _pull]),
          child: RepaintBoundary(
            child: ListenableBuilder(
              listenable: _changes,
              builder: (_, _) => _interior(ToothRewards.read()),
            ),
          ),
          builder: (_, child) {
            final entry = widget.entrance.value;
            final zoom = const Interval(
              0,
              .58,
              curve: Curves.easeOutCubic,
            ).transform(entry);
            final open =
                const Interval(
                  .25,
                  1,
                  curve: Curves.easeInOutCubic,
                ).transform(entry) *
                (1 - _pull.value);
            return Transform.translate(
              offset: Offset(w * .35 * (1 - zoom), 0),
              child: Transform.scale(
                scale: .30 + .70 * zoom,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: inset,
                      width: width,
                      top: 0,
                      bottom: 0,
                      child: IgnorePointer(ignoring: open < .98, child: child),
                    ),
                    if (open < 1)
                      Positioned(
                        left: inset,
                        width: width,
                        top: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(31),
                              color: const Color(
                                0xff003c58,
                              ).withValues(alpha: (1 - open) * .43),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: inset,
                      width: width,
                      top: 1,
                      bottom: 1,
                      child: IgnorePointer(child: _door(open, width)),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: inset,
                      child: Semantics(
                        button: true,
                        label: context.tr('food_table'),
                        child: GestureDetector(
                          key: const ValueKey('fridge-hinge'),
                          behavior: HitTestBehavior.opaque,
                          onTap: _close,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _door(double open, double width) {
    final angle = open * math.pi * .553;
    return Transform(
      alignment: Alignment.centerLeft,
      transform:
          Matrix4.identity()
            ..setEntry(3, 2, -.12 / width)
            ..rotateY(-angle),
      child: RepaintBoundary(
        child: CustomPaint(
          painter:
              angle > math.pi / 2
                  ? const _DoorLiner()
                  : const FridgeArt(frontOnly: true),
        ),
      ),
    );
  }

  Widget _interior(ToothRewards rewards) {
    final canBuy = Treat.values.any(
      (food) => !rewards.plate.contains(food) && rewards.coins >= food.price,
    );
    final hint =
        _failed
            ? 'save_failed'
            : rewards.plate.length == Treat.values.length
            ? 'food_on_table'
            : !canBuy
            ? 'food_no_coins'
            : 'food_choose';
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffc2fff2), Color(0xff69e2ce), Color(0xff28aca9)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66042640),
            offset: Offset(2, 17),
            blurRadius: 24,
          ),
          BoxShadow(color: Color(0xff147779), offset: Offset(2, 6)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 13),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 4, 7),
              child: Row(
                children: [
                  const Icon(
                    Icons.ac_unit_rounded,
                    color: Color(0xff0c656e),
                    size: 21,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: FittedBox(
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.tr('food_fridge'),
                        style: const TextStyle(
                          color: Color(0xff145066),
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(19),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.monetization_on_rounded,
                          color: Color(0xffffa717),
                          size: 21,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${rewards.coins}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21),
                child: CustomPaint(
                  painter: const _FridgeCavity(),
                  child: Column(
                    children: [
                      const SizedBox(height: 21),
                      for (final group in FoodGroup.values)
                        Expanded(flex: 3, child: _shelf(group, rewards)),
                      Expanded(flex: 2, child: _tray(rewards, hint)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shelf(FoodGroup group, ToothRewards rewards) => CustomPaint(
    painter: const _GlassShelf(),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 110;
        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 1, 10, 11),
          child: Column(
            children: [
              SizedBox(
                height: compact ? 15 : 20,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    context.tr('food_${group.name}'),
                    style: const TextStyle(
                      fontSize: 14,
                      color: _mint,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    for (final food in group.items)
                      Expanded(child: _choice(food, rewards, compact)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _choice(Treat food, ToothRewards rewards, bool compact) {
    final bought = rewards.plate.contains(food);
    final available = !_saving && !bought && rewards.coins >= food.price;
    final name = context.tr('room_${food.name}');
    final art = CustomPaint(painter: FruitArt(food));
    final label = Text(
      name,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: _ink,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              enabled: available,
              label:
                  bought
                      ? '$name, ${context.tr("food_on_table")}'
                      : '$name, ${food.price} ${context.tr("pet_coins")}, ${context.tr("food_health")} +${food.health}',
              excludeSemantics: true,
              onTap: available ? () => _buy(food) : null,
              child: GestureDetector(
                key: ValueKey('take-${food.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: available ? () => _buy(food) : null,
                child: Draggable<Treat>(
                  data: food,
                  affinity: Axis.vertical,
                  maxSimultaneousDrags: available ? 1 : 0,
                  feedback: SizedBox.square(dimension: 76, child: art),
                  childWhenDragging: Opacity(
                    opacity: .25,
                    child: Center(
                      child: AspectRatio(aspectRatio: 1, child: art),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: AnimatedOpacity(
                              opacity: bought ? .35 : 1,
                              duration: Duration(
                                milliseconds: _reduced ? 0 : 200,
                              ),
                              child: art,
                            ),
                          ),
                        ),
                      ),
                      if (!compact)
                        SizedBox(
                          height: 17,
                          child: FittedBox(fit: BoxFit.scaleDown, child: label),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: compact ? 21 : 26,
            width: double.infinity,
            child:
                bought
                    ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: _mint,
                            size: 16,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            context.tr('food_on_table'),
                            style: const TextStyle(
                              color: _mint,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    )
                    : FilledButton(
                      key: ValueKey('buy-${food.name}'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xff205bbb),
                        foregroundColor: Colors.white,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        textStyle: Theme.of(
                          context,
                        ).textTheme.labelLarge?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: available ? () => _buy(food) : null,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.monetization_on_rounded,
                              color: Color(0xffffc442),
                              size: 16,
                            ),
                            Text('${food.price}'),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.favorite_rounded,
                              color: Color(0xffff91ac),
                              size: 13,
                            ),
                            Text('+${food.health}'),
                          ],
                        ),
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _tray(ToothRewards rewards, String hint) => DragTarget<Treat>(
    key: const ValueKey('fridge-tray'),
    onWillAcceptWithDetails:
        (d) =>
            !_saving &&
            !rewards.plate.contains(d.data) &&
            rewards.coins >= d.data.price,
    onAcceptWithDetails: (d) => _buy(d.data),
    builder:
        (_, hover, _) => AnimatedContainer(
          duration: Duration(milliseconds: _reduced ? 0 : 160),
          margin: const EdgeInsets.fromLTRB(7, 3, 7, 6),
          padding: const EdgeInsets.fromLTRB(7, 2, 7, 5),
          decoration: BoxDecoration(
            color:
                hover.isEmpty
                    ? const Color(0xffd0f6f7)
                    : const Color(0xff91ffd6),
            border: Border.all(color: Colors.white, width: 2),
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(color: Color(0xff61b6cb), offset: Offset(0, 3)),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (rewards.plate.isEmpty)
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Icon(
                          Icons.move_to_inbox_rounded,
                          color: _mint,
                          size: 30,
                        ),
                      )
                    else
                      for (final f in rewards.plate)
                        Flexible(
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey('tray-${f.name}'),
                            tween: Tween(begin: 0, end: 1),
                            duration: Duration(
                              milliseconds: _reduced ? 0 : 360,
                            ),
                            curve: Curves.easeOutBack,
                            builder:
                                (_, t, child) =>
                                    Transform.scale(scale: t, child: child),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: CustomPaint(painter: FruitArt(f)),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 235,
                    child: Text(
                      context.tr(hint),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _failed ? Colors.red : _ink,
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
