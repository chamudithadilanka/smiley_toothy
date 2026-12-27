import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/localization_service.dart';
import '../../models/schedule_model.dart';
import '../../service/tooth_care.dart';
import '../../service/tooth_rewards.dart';
import '../home_screen/widgets/animated_tooth.dart';
import 'care_builder.dart';
import 'enamel.dart';
import 'wash_effects.dart';

Future<void> openToothWash(BuildContext context, ScheduleModel slot) async {
  if (!ToothCare.eligible(slot) || ModalRoute.of(context)?.isCurrent != true) {
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => ToothWashScreen(slot: slot),
    ),
  );
}

class ToothWashScreen extends StatelessWidget {
  const ToothWashScreen({super.key, required this.slot});
  final ScheduleModel slot;

  @override
  Widget build(BuildContext context) => CareBuilder(
    builder:
        (care) => _WashGame(
          key: ObjectKey(slot),
          slot: slot,
          unlocked: care.canWash(slot),
        ),
  );
}

class _WashGame extends StatefulWidget {
  const _WashGame({super.key, required this.slot, required this.unlocked});
  final ScheduleModel slot;
  final bool unlocked;

  @override
  State<_WashGame> createState() => _WashGameState();
}

class _WashGameState extends State<_WashGame> with TickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );
  late final _water = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  final _left = List<double>.filled(spots.length, 1);
  bool _clean = false;
  bool _washing = false;
  Offset? _position;
  bool _started = false;
  double get _progress =>
      (1 - _left.reduce((a, b) => a + b) / spots.length).clamp(0, 1);
  bool get _ready => _left.every((v) => v == 0);
  bool get _night => widget.slot.title == 'Night';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.reset();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _water.dispose();
    super.dispose();
  }

  void _move(Offset point, double side, {bool start = false}) {
    if (_ready) return;
    final next = Offset(
      (point.dx / side).clamp(0, 1),
      (point.dy / side).clamp(0, 1),
    );
    setState(() {
      if (!start && _position != null) scrub(_left, _position!, next);
      _position = next;
      _started = true;
    });
    if (_ready && !MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _wash() async {
    if (!_ready || _washing || _clean) return;
    setState(() => _washing = true);
    try {
      if (!MediaQuery.disableAnimationsOf(context)) {
        await _water.forward(from: 0).orCancel;
      }
      if (!mounted) return;
      // The active routine can change during the rinse animation.
      final saved = await ToothCare.wash(widget.slot);
      if (!mounted) return;
      if (!saved) {
        _water.reset();
        setState(() => _washing = false);
        return;
      }
      setState(() {
        _clean = true;
        _washing = false;
      });
      if (!MediaQuery.disableAnimationsOf(context)) {
        HapticFeedback.lightImpact();
      }
    } on TickerCanceled {
      return;
    } catch (_) {
      if (!mounted) return;
      _water.reset();
      setState(() => _washing = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('save_failed'))));
    }
  }

  // Screen-reader users can clean the next patch with an accessibility tap.
  void _accessibleStroke() {
    final i = _left.indexWhere((amount) => amount > 0);
    if (i < 0) return;
    setState(() {
      _left[i] = 0;
      _position = spots[i];
      _started = true;
    });
  }

  Widget _board(double side) {
    final mood =
        _clean
            ? ToothStatus.happy
            : _progress > .44
            ? ToothStatus.normal
            : ToothStatus.sad;
    return Semantics(
      label: context.tr(
        _clean
            ? 'wash_clean'
            : _ready
            ? 'wash_rinse'
            : 'wash_drag',
      ),
      value: '${(_progress * 100).floor()}%',
      onTap: _ready ? null : _accessibleStroke,
      child: GestureDetector(
        key: const ValueKey('wash-board'),
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onPanDown: (d) => _move(d.localPosition, side, start: true),
        onPanUpdate: (d) => _move(d.localPosition, side),
        child: SizedBox.square(
          dimension: side,
          child: ClipRect(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _water,
                child: AnimatedSwitcher(
                  duration: Duration(
                    milliseconds:
                        MediaQuery.disableAnimationsOf(context) ? 0 : 280,
                  ),
                  layoutBuilder:
                      (face, old) => Stack(
                        fit: StackFit.expand,
                        children: [...old, if (face != null) face],
                      ),
                  child: ToothFace(
                    key: ValueKey(mood),
                    status: mood,
                    clock: _clock,
                  ),
                ),
                builder:
                    (_, face) => CustomPaint(
                      foregroundPainter: WashEffects(
                        clock: _clock,
                        position: _position,
                        brushing: !_ready,
                        rinse: _water.value,
                        clean: _clean,
                        started: _started,
                      ),
                      child: CustomPaint(
                        foregroundPainter:
                            _clean
                                ? null
                                : EnamelPainter(
                                  1,
                                  residue: _left,
                                  rinse: _water.value,
                                ),
                        child: face,
                      ),
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.unlocked && !_clean && !_washing) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(context.tr('wash_locked'), textAlign: TextAlign.center),
          ),
        ),
      );
    }
    final accent = _night ? const Color(0xff6251dc) : const Color(0xff1467ed);
    final status =
        _clean
            ? 'wash_clean'
            : _washing
            ? 'wash_rinsing'
            : _ready
            ? 'wash_ready'
            : 'wash_drag';
    final pct = _ready ? 100 : math.min(99, (_progress * 100).floor());
    return PopScope(
      canPop: !_washing,
      child: Scaffold(
        backgroundColor:
            _night ? const Color(0xff292563) : const Color(0xff105fe8),
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -.05),
              radius: .85,
              colors:
                  _night
                      ? const [
                        Color(0xffaca2ff),
                        Color(0xff5449be),
                        Color(0xff211c55),
                      ]
                      : const [
                        Color(0xffa7f3ff),
                        Color(0xff359aff),
                        Color(0xff0742d9),
                      ],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final side = math.min(
                  box.maxWidth * .98,
                  (box.maxHeight * .54).clamp(230.0, 460.0),
                );
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          child: Row(
                            children: [
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.white24,
                                  foregroundColor: Colors.white,
                                ),
                                tooltip: context.tr('back'),
                                onPressed:
                                    _washing
                                        ? null
                                        : () => Navigator.pop(context),
                                icon: const Icon(Icons.close_rounded),
                              ),
                              Expanded(
                                child: Text(
                                  context.tr(
                                    _night
                                        ? 'night_routine'
                                        : 'morning_routine',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 48,
                                child: Icon(
                                  _night
                                      ? Icons.nightlight_round
                                      : Icons.wb_sunny_rounded,
                                  color: const Color(0xffffdf77),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Text(
                            context.tr(
                              _clean
                                  ? 'wash_shine'
                                  : _ready
                                  ? 'wash_rinse'
                                  : 'wash_title',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 26,
                            ),
                          ),
                        ),
                        _board(side),
                        if (_clean)
                          Text(
                            '+${ToothRewards.washCoins} ${context.tr('pet_coins')}  ·  +${ToothRewards.washCoins} XP',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        Container(
                          constraints: const BoxConstraints(maxWidth: 460),
                          margin: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x30112777),
                                blurRadius: 24,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _clean
                                        ? Icons.auto_awesome_rounded
                                        : _ready
                                        ? Icons.water_drop_rounded
                                        : Icons.brush_rounded,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      context.tr(
                                        _ready ? 'progress' : 'brushing',
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xff193467),
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$pct%',
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              LinearProgressIndicator(
                                minHeight: 10,
                                value: _progress,
                                borderRadius: BorderRadius.circular(12),
                                backgroundColor: const Color(0xffe5effd),
                                color:
                                    _ready ? const Color(0xff00b99a) : accent,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                context.tr(status),
                                textAlign: TextAlign.center,
                                semanticsLabel: context.tr(status),
                                style: const TextStyle(
                                  color: Color(0xff435e88),
                                  fontWeight: FontWeight.w500,
                                  fontSize: 15,
                                ),
                              ),
                              if (_ready) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: accent,
                                      minimumSize: const Size(0, 52),
                                    ),
                                    onPressed:
                                        _washing
                                            ? null
                                            : _clean
                                            ? () => Navigator.pop(context)
                                            : _wash,
                                    icon: Icon(
                                      _clean
                                          ? Icons.check_rounded
                                          : Icons.water_drop_rounded,
                                    ),
                                    label: Text(
                                      context.tr(
                                        _clean ? 'done' : 'wash_rinse',
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
