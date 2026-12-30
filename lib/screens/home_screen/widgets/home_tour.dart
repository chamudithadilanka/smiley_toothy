import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../color_theme/profile_look.dart';
import '../../../l10n/localization_service.dart';
import '../../../service/hive_service.dart';
import 'animated_tooth.dart';

enum HomeTip {
  toothy('room_title', round: true),
  menu('menu', round: true),
  bell('notifications', round: true),
  nextBrush('tour_next'),
  tracker('toothbrush_tracker'),
  streak('daily_strike'),
  shop('pet_shop'),
  calendar('calendar', round: true),
  profile('profile', round: true);

  const HomeTip(this.title, {this.round = false});
  final String title;
  final bool round;
}

/// Scoped to one dashboard, including its floating bottom navigation bar.
class HomeTourTargets {
  final _keys = {
    for (final tip in HomeTip.values) tip: GlobalKey(debugLabel: tip.name),
  };
  GlobalKey operator [](HomeTip tip) => _keys[tip]!;
}

class HomeTour extends StatefulWidget {
  const HomeTour({super.key, required this.targets, required this.onFinish});
  final HomeTourTargets targets;
  final VoidCallback onFinish;

  @override
  State<HomeTour> createState() => _HomeTourState();
}

class _HomeTourState extends State<HomeTour>
    with SingleTickerProviderStateMixin {
  HomeTip _tip = HomeTip.toothy;
  Rect? _target;
  late final _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  bool get _last => _tip == HomeTip.values.last;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(_track);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _bounce.reset();
    } else if (!_bounce.isAnimating) {
      _bounce.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  Rect? _bounds(HomeTip tip) {
    final object = widget.targets[tip].currentContext?.findRenderObject();
    final overlay = context.findRenderObject();
    if (object is! RenderBox ||
        !object.attached ||
        !object.hasSize ||
        overlay == null) {
      return null;
    }
    // Use the actual transformed bounds, including FittedBox and tab insets.
    final rect = MatrixUtils.transformRect(
      object.getTransformTo(overlay),
      Offset.zero & object.size,
    );
    if (rect.isEmpty || !rect.isFinite) return null;
    if (tip.round) {
      return Rect.fromCircle(
        center: rect.center,
        radius: rect.shortestSide / 2 + 6,
      );
    }
    return rect.inflate(4);
  }

  // Track the dashboard's entrance animation, rotation and text reflows.
  // A post-frame callback observes existing frames without requesting frames.
  void _track(Duration _) {
    if (!mounted) return;
    final rect = _bounds(_tip);
    if (rect != _target) setState(() => _target = rect);
    WidgetsBinding.instance.addPostFrameCallback(_track);
  }

  void _move(int delta) {
    final next = _tip.index + delta;
    if (next >= HomeTip.values.length) {
      widget.onFinish();
      return;
    }
    if (next < 0) return;
    setState(() {
      _tip = HomeTip.values[next];
      _target = _bounds(_tip);
    });
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        if (_tip.index == 0) {
          widget.onFinish();
        } else {
          _move(-1);
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          type: MaterialType.transparency,
          child: LayoutBuilder(
            builder: (context, box) {
              if (target == null) {
                return Align(
                  alignment: Alignment.topRight,
                  child: SafeArea(
                    child: TextButton(
                      onPressed: widget.onFinish,
                      child: Text(context.tr('skip')),
                    ),
                  ),
                );
              }
              final safe = MediaQuery.paddingOf(
                context,
              ).deflateRect(Offset.zero & box.biggest).deflate(12);
              final above = target.top - safe.top;
              final below = safe.bottom - target.bottom;
              final left = target.left - safe.left;
              final right = safe.right - target.right;
              final horizontal =
                  math.max(left, right) > 240 && math.max(above, below) < 230;
              final before = horizontal ? left > right : above > below;
              final room =
                  horizontal ? math.max(left, right) : math.max(above, below);
              const space = 38.0;
              final width = math.min(
                380.0,
                horizontal ? room - space : safe.width,
              );
              final height =
                  horizontal ? safe.height : math.max(110.0, room - space);
              final x =
                  horizontal
                      ? (before
                          ? target.left - space - width
                          : target.right + space)
                      : (target.center.dx - width / 2).clamp(
                        safe.left,
                        safe.right - width,
                      );
              final y =
                  horizontal
                      ? safe.top
                      : before
                      ? safe.top
                      : math.min(target.bottom + space, safe.bottom - height);
              final pointer =
                  horizontal
                      ? Offset(
                        before ? target.left - 19 : target.right + 19,
                        target.center.dy,
                      )
                      : Offset(
                        target.center.dx,
                        before ? target.top - 19 : target.bottom + 19,
                      );
              final direction =
                  horizontal
                      ? (before ? Icons.east_rounded : Icons.west_rounded)
                      : (before ? Icons.south_rounded : Icons.north_rounded);
              final shift =
                  (horizontal ? const Offset(1, 0) : const Offset(0, 1)) *
                  (before ? .10 : -.10);
              return Stack(
                fit: StackFit.expand,
                children: [
                  const ModalBarrier(
                    dismissible: false,
                    color: Colors.transparent,
                  ),
                  IgnorePointer(
                    child: CustomPaint(painter: _Spotlight(target, _tip.round)),
                  ),
                  Positioned.fromRect(
                    rect: Rect.fromCenter(
                      center: pointer,
                      width: 34,
                      height: 34,
                    ),
                    child: SlideTransition(
                      position: Tween(
                        begin: -shift,
                        end: shift,
                      ).animate(_bounce),
                      child: Icon(
                        direction,
                        color: const Color(0xffffdf64),
                        size: 34,
                        shadows: const [
                          Shadow(
                            color: Color(0x99152f75),
                            blurRadius: 5,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: x,
                    top: y,
                    width: width,
                    height: height,
                    child: Align(
                      alignment:
                          horizontal
                              ? Alignment.center
                              : before
                              ? Alignment.bottomCenter
                              : Alignment.topCenter,
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey(_tip),
                        tween: Tween(begin: 0, end: 1),
                        duration:
                            MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        builder:
                            (_, value, child) => Opacity(
                              opacity: value,
                              child: Transform.scale(
                                scale: .94 + .06 * value,
                                child: child,
                              ),
                            ),
                        child: _card(context, width, height),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, double width, double height) {
    final look = ProfileLook.from(HivService.getUser()?.gender);
    final compact = height < 200 || width < 300;
    final accent = look.primary;
    final n = _tip.index + 1;
    final total = HomeTip.values.length;
    return Material(
      color: Colors.white,
      elevation: 10,
      shadowColor: const Color(0x66102865),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(
            value: n / total,
            color: accent,
            backgroundColor: look.border,
            minHeight: 4,
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(14, compact ? 5 : 10, 16, 0),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ExcludeSemantics(
                          child: IgnorePointer(
                            child: SizedBox.square(
                              dimension: compact ? 40 : 58,
                              child: AnimatedTooth(
                                status: ToothStatus.happy,
                                onTap: () {},
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            context.tr(_tip.title),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: compact ? 16 : 18,
                              color: const Color(0xff153362),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$n / $total',
                          style: TextStyle(
                            color: accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      context.tr('tour_${_tip.name}'),
                      style: TextStyle(
                        color: const Color(0xff364e74),
                        fontSize: compact ? 14 : 15,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              8,
              compact ? 2 : 7,
              12,
              compact ? 5 : 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: const ValueKey('tour-skip'),
                      onPressed: widget.onFinish,
                      child: Text(
                        context.tr('skip'),
                        style: const TextStyle(
                          color: Color(0xff52648a),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                if (n > 1)
                  IconButton(
                    key: const ValueKey('tour-back'),
                    tooltip: context.tr('back'),
                    onPressed: () => _move(-1),
                    icon: Icon(Icons.arrow_back_rounded, color: accent),
                  ),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('tour-next'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                    ),
                    onPressed: () => _move(1),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            context.tr(_last ? 'done' : 'next'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          _last
                              ? Icons.check_rounded
                              : Icons.arrow_forward_rounded,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Spotlight extends CustomPainter {
  const _Spotlight(this.target, this.round);
  final Rect target;
  final bool round;

  @override
  void paint(Canvas canvas, Size size) {
    final focus = RRect.fromRectAndRadius(
      target,
      Radius.circular(round ? target.shortestSide / 2 : 22),
    );
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(focus),
      Paint()..color = const Color(0xc5091538),
    );
    canvas.drawRRect(
      focus,
      Paint()
        ..color = const Color(0xffffdf64)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Spotlight old) =>
      target != old.target || round != old.round;
}
