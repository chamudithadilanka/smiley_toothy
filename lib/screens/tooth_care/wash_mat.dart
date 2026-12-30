import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../color_theme/profile_look.dart';
import '../../custom_widgets/tooth_outfit.dart';
import '../../l10n/localization_service.dart';
import '../../models/schedule_model.dart';
import '../../service/tooth_care.dart';
import '../home_screen/widgets/animated_tooth.dart';
import 'care_builder.dart';
import 'enamel.dart';
import 'hand_shower.dart';
import 'wash_effects.dart';
import 'wash_tools.dart';

/// Kept by the room so a visit to another tab doesn't erase the foam.
class WashSession {
  WashSession(this.slot, {required this.clean});

  final ScheduleModel slot;
  final left = List<double>.filled(spots.length, 1);
  final colors = List<Color>.filled(spots.length, Paste.mint.color);
  Paste paste = Paste.mint;
  bool clean;
  bool polishing = false;

  bool get idle => clean && !polishing;
  bool get ready => left.every((v) => v == 0);
  bool get canRinse => clean || ready;
  int get progress =>
      ready
          ? 100
          : math.min(
            99,
            ((1 - left.reduce((a, b) => a + b) / spots.length) * 100).floor(),
          );
  String get message =>
      idle
          ? 'wash_shine'
          : ready
          ? 'wash_ready'
          : polishing
          ? 'care_polish_hint'
          : 'wash_drag';

  void finish() {
    clean = true;
    polishing = false;
    left.fillRange(0, left.length, 1);
  }
}

class WashMat extends StatefulWidget {
  const WashMat({
    super.key,
    required this.session,
    required this.look,
    required this.care,
    required this.clock,
    required this.water,
    required this.bathing,
    required this.rinsing,
    required this.onFlow,
    required this.onRinse,
    required this.onChanged,
  });

  final WashSession? session;
  final ProfileLook look;
  final ToothCare care;
  final Animation<double> clock;
  final AnimationController water;
  final bool bathing, rinsing;
  final ValueChanged<bool> onFlow;
  final VoidCallback onRinse, onChanged;

  @override
  State<WashMat> createState() => _WashMatState();
}

class _WashMatState extends State<WashMat> {
  // RoomArt and all gesture targets share this 400 x 470 canvas.
  static const origin = Offset(63, 96);
  static const side = 274.0;
  static const cup = Offset(303, 80);
  Offset? _position;
  bool get _busy => widget.rinsing || widget.bathing;
  bool get _canBrush =>
      !_busy && widget.session != null && !widget.session!.ready;

  void _select(Paste paste) {
    if (!_canBrush) return;
    final session = widget.session!;
    session.paste = paste;
    if (session.clean) session.polishing = true;
    widget.onChanged();
    if (!MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.selectionClick();
    }
  }

  void _move(Offset point, {bool start = false}) {
    if (!_canBrush) return;
    final session = widget.session!;
    final next = Offset(
      (point.dx / side).clamp(-.2, 1.2),
      (point.dy / side).clamp(0, 1.1),
    );
    final before = session.progress;
    final wasIdle = session.idle;
    if (wasIdle) session.polishing = true;
    if (!start && _position != null) {
      scrub(
        session.left,
        _position!,
        next,
        onBrush: (i) => session.colors[i] = session.paste.color,
      );
    }
    setState(() => _position = session.ready ? null : next);
    if (wasIdle || before != session.progress) widget.onChanged();
    if (session.ready && !MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.lightImpact();
    }
  }

  void _release() {
    if (mounted && _position != null) setState(() => _position = null);
  }

  void _accessibleStroke() {
    if (!_canBrush) return;
    final s = widget.session!;
    final i = s.left.indexWhere((amount) => amount > 0);
    if (i < 0) return;
    if (s.clean) s.polishing = true;
    s.left[i] = 0;
    s.colors[i] = s.paste.color;
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final canPour = !widget.rinsing && session != null && session.canRinse;
    final board =
        session == null
            ? AnimatedTooth(
              status: widget.care.mood,
              look: widget.look,
              onTap: () {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text(context.tr('wash_locked'))),
                  );
              },
              plaque: widget.care.plaque,
              frame: ToothFrame.game,
              showEvolutionStars: false,
            )
            : _board(session);
    final stage = Stack(
      children: [
        Positioned(
          left: session == null ? 51 : origin.dx,
          top: session == null ? 84 : origin.dy,
          width: session == null ? 298 : side,
          height: session == null ? 298 : side,
          child: board,
        ),
        Positioned(
          left: cup.dx,
          top: cup.dy,
          width: 97,
          height: 265,
          child: Semantics(
            label: context.tr('care_brush'),
            button: true,
            enabled: _canBrush,
            onTap: _canBrush ? _accessibleStroke : null,
            child: GestureDetector(
              key: const ValueKey('room-brush'),
              dragStartBehavior: DragStartBehavior.down,
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onPanStart:
                  !_canBrush
                      ? null
                      : (d) =>
                          _move(d.localPosition + cup - origin, start: true),
              onPanUpdate:
                  !_canBrush
                      ? null
                      : (d) => _move(d.localPosition + cup - origin),
              onPanEnd: !_canBrush ? null : (_) => _release(),
              onPanCancel: !_canBrush ? null : _release,
              child: BrushCup(
                clock: widget.clock,
                lifted: _position != null,
                paste:
                    _canBrush && session?.idle == false ? session?.paste : null,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: HandShower(
            enabled: canPour && _position == null,
            onFlow: widget.onFlow,
            onRinsed: session == null || session.idle ? null : widget.onRinse,
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        final scale = math.min(box.maxWidth / 400, box.maxHeight / 470);
        // Short screens have more wall beside the hat than above it.
        final margin = (box.maxWidth - 400 * scale) / 2;
        final wallHeight = box.maxHeight - 351 * scale;
        final beside = wallHeight < box.maxWidth * .39;
        final left = math.max(5.0, margin - 42 * scale);
        final width = math.min(
          112.0,
          beside ? margin + 78 * scale - left : box.maxWidth * .255,
        );
        final height = math.min(
          width * 2.04,
          (beside ? box.maxHeight : wallHeight) * .90,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
              child: SizedBox(width: 400, height: 470, child: stage),
            ),
            Positioned(
              top: math.min(22, wallHeight * .06),
              left: left,
              width: width,
              height: height,
              child: PasteCabinet(
                selected: session?.paste,
                onSelect: _canBrush ? _select : null,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _board(WashSession s) {
    final canPour = !_busy && s.canRinse && !s.idle;
    final mood =
        s.idle
            ? ToothStatus.happy
            : s.clean || s.progress > 44
            ? ToothStatus.normal
            : ToothStatus.sad;
    return Semantics(
      label: context.tr(s.message),
      value: s.idle ? null : '${s.progress}%',
      onTap:
          _canBrush
              ? _accessibleStroke
              : canPour
              ? widget.onRinse
              : null,
      child: GestureDetector(
        key: const ValueKey('wash-board'),
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onPanDown:
            !_canBrush ? null : (d) => _move(d.localPosition, start: true),
        onPanUpdate: !_canBrush ? null : (d) => _move(d.localPosition),
        onPanEnd: !_canBrush ? null : (_) => _release(),
        onPanCancel: !_canBrush ? null : _release,
        // A new downward swipe can also pour water after the last stroke.
        onVerticalDragUpdate:
            !canPour || _canBrush
                ? null
                : (d) {
                  if (d.delta.dy > 0) {
                    widget.water.value = (widget.water.value +
                            d.delta.dy / (side * .68))
                        .clamp(0, .95);
                  }
                },
        onVerticalDragEnd:
            !canPour || _canBrush
                ? null
                : (_) {
                  if (widget.water.value > .12) {
                    widget.onRinse();
                  } else {
                    widget.water.reset();
                  }
                },
        onVerticalDragCancel: !canPour || _canBrush ? null : widget.water.reset,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: widget.water,
            child: AnimatedSwitcher(
              duration: Duration(
                milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 280,
              ),
              layoutBuilder:
                  (face, old) => Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: [...old, if (face != null) face],
                  ),
              child: ToothOutfit(
                key: ValueKey(mood),
                frame: ToothFrame.wash,
                asset: mood.asset,
                look: widget.look,
                showEvolutionStars: false,
                child: ToothFace(
                  status: mood,
                  clock: widget.clock,
                  bathing: _busy,
                ),
              ),
            ),
            builder:
                (_, face) => CustomPaint(
                  foregroundPainter: WashEffects(
                    clock: widget.clock,
                    position: _position,
                    paste: s.paste.color,
                    rinse: widget.water.value,
                    clean: s.idle && !_busy,
                  ),
                  child: CustomPaint(
                    foregroundPainter:
                        s.idle
                            ? null
                            : EnamelPainter(
                              1,
                              residue: s.left,
                              foamOnly: s.polishing,
                              foamColors: s.colors,
                              rinse: widget.water.value,
                            ),
                    child: face,
                  ),
                ),
          ),
        ),
      ),
    );
  }
}
