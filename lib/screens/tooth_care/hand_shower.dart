import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../l10n/localization_service.dart';
import 'room_art.dart';

/// Laid over the play area. Only the nozzle intercepts touches.
class HandShower extends StatefulWidget {
  static const sprayDuration = Duration(milliseconds: 2100);
  const HandShower({
    super.key,
    required this.onFlow,
    this.onRinsed,
    this.enabled = true,
    this.compact = false,
  });
  final ValueChanged<bool> onFlow;
  final VoidCallback? onRinsed;
  final bool enabled;
  final bool compact;
  @override
  State<HandShower> createState() => _HandShowerState();
}

class _HandShowerState extends State<HandShower> with TickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 810),
  );
  late final _return = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    value: 1,
  );
  Offset _offset = Offset.zero;
  bool _running = false;
  bool _dragging = false;
  bool _held = false;
  Timer? _tapTimer;
  late final AppLifecycleListener _lifecycle;
  bool get _reduced => MediaQuery.disableAnimationsOf(context);
  Offset get _position =>
      _offset * (1 - Curves.easeOutBack.transform(_return.value));

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _stop);
  }

  @override
  void didUpdateWidget(HandShower oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_running && !widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !widget.enabled) _stop();
      });
    }
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
    _lifecycle.dispose();
    _return.dispose();
    _clock.dispose();
    super.dispose();
  }

  void _start() {
    _tapTimer?.cancel();
    if (_running || !widget.enabled) return;
    _offset = _position;
    _return.reset();
    if (!_reduced) _clock.repeat();
    setState(() => _running = true);
    widget.onFlow(true);
  }

  void _stop({bool finished = false}) {
    _tapTimer?.cancel();
    _dragging = false;
    _held = false;
    if (!_running || !mounted) return;
    _clock.stop();
    if (_reduced) {
      _return.value = 1;
    } else {
      _return.forward();
    }
    setState(() => _running = false);
    if (finished && widget.onRinsed != null) {
      widget.onRinsed!();
    } else {
      widget.onFlow(false);
    }
  }

  void _finish() {
    _stop(finished: true);
  }

  void _tap() {
    if (_held) {
      _finish();
      return;
    }
    _start();
    _tapTimer = Timer(HandShower.sprayDuration, _finish);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final scale = widget.compact ? math.min(.72, size.width / 400) : 1.0;
      final anchor = Offset(size.width / 2, (widget.compact ? 33 : 39) * scale);
      return AnimatedBuilder(
        animation: _return,
        builder: (context, _) {
          final center = anchor + _position;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: ShowerArt(_clock, center, scale, _running),
                  ),
                ),
              ),
              if (widget.enabled)
                Positioned.fromRect(
                  rect: Rect.fromCenter(
                    center: center,
                    width: 158 * scale,
                    height: math.max(52, 76 * scale),
                  ),
                  child: Semantics(
                    button: true,
                    label: context.tr('care_water'),
                    child: Listener(
                      onPointerCancel: (_) => _stop(),
                      child: GestureDetector(
                        key: const ValueKey('shower-head'),
                        behavior: HitTestBehavior.opaque,
                        dragStartBehavior: DragStartBehavior.down,
                        onTapDown: (_) {
                          _start();
                          _tapTimer = Timer(
                            const Duration(milliseconds: 180),
                            () => _held = true,
                          );
                        },
                        onTap: _tap,
                        onPanStart: (_) {
                          _dragging = true;
                          _start();
                        },
                        onPanUpdate: (d) {
                          if (!_dragging) return;
                          final p = _offset + d.delta;
                          final reach = size.width / 2 - 79 * scale;
                          setState(
                            () =>
                                _offset = Offset(
                                  p.dx.clamp(-reach, reach),
                                  // Keep the spray over the face, with the
                                  // solid nozzle above the character's eyes.
                                  p.dy.clamp(-10 * scale, size.height * .22),
                                ),
                          );
                        },
                        onPanEnd: (_) => _finish(),
                        onPanCancel: () {
                          if (_dragging) _stop();
                        },
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );
    },
  );
}
