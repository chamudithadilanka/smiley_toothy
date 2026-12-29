import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/localization_service.dart';
import '../../custom_widgets/tooth_outfit.dart';
import '../../models/schedule_model.dart';
import '../../service/tooth_care.dart';
import '../../service/tooth_rewards.dart';
import '../home_screen/widgets/animated_tooth.dart';
import 'bedtime_scene.dart';
import 'care_builder.dart';
import 'care_sound.dart';
import 'hand_shower.dart';
import 'enamel.dart';
import 'wash_effects.dart';

Future<void> openToothWash(
  BuildContext context,
  ScheduleModel slot, {
  bool play = false,
}) async {
  final care = ToothCare.today();
  final allowed = play ? identical(care.friendSlot, slot) : care.canWash(slot);
  if (!allowed || ModalRoute.of(context)?.isCurrent != true) {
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
    builder: (care) => _WashGame(key: ObjectKey(slot), slot: slot, care: care),
  );
}

class _WashGame extends StatefulWidget {
  const _WashGame({super.key, required this.slot, required this.care});
  final ScheduleModel slot;
  final ToothCare care;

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
  final _spray = CareSound.shower();
  final _voice = MoodSounds();
  late final AppLifecycleListener _lifecycle;
  bool _bathing = false;
  bool _waterAudible = false;
  bool _earned = false;
  bool _polishing = false;
  bool _inBed = false;
  bool _savingSleep = false;
  bool get _clean => identical(widget.care.friendSlot, widget.slot);
  bool get _asleep => _clean && widget.care.asleep;
  bool get _bed => _inBed || _asleep;
  bool get _brushing => !_ready && (!_clean || _polishing);
  bool _washing = false;
  Offset? _position;
  bool _started = false;
  double get _progress =>
      (1 - _left.reduce((a, b) => a + b) / spots.length).clamp(0, 1);
  bool get _ready => _left.every((v) => v == 0);
  bool get _night => widget.slot.title == 'Night';

  @override
  void initState() {
    super.initState();
    _spray.prepare();
    _water.addListener(_syncSound);
    _lifecycle = AppLifecycleListener(
      onInactive: () {
        _spray.stop();
        _voice.stop();
      },
    );
    if (!_asleep) _voice.react(happy: _clean);
  }

  void _syncSound() {
    final active = _bathing || (_water.value > 0 && _water.value < 1);
    if (_waterAudible == active) return;
    _waterAudible = active;
    if (active) {
      _voice.stop();
      _spray.play();
    } else {
      _spray.stop();
    }
  }

  void _flow(bool running) {
    if (!mounted) return;
    setState(() => _bathing = running);
    _syncSound();
  }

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
    _lifecycle.dispose();
    _spray.dispose();
    _voice.dispose();
    _clock.dispose();
    _water.dispose();
    super.dispose();
  }

  void _move(Offset point, double side, {bool start = false}) {
    if (!_brushing || _washing) return;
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
    if (_bathing) _flow(false);
    setState(() => _washing = true);
    try {
      if (!MediaQuery.disableAnimationsOf(context)) {
        await _water.forward().orCancel;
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
        _earned = true;
        _washing = false;
        _water.reset();
      });
      _voice.react(happy: true);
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

  void _polish() {
    if (_washing || _asleep) return;
    if (_bathing) _flow(false);
    setState(() {
      _inBed = false;
      _polishing = true;
      _position = null;
      _started = false;
      _left.fillRange(0, _left.length, 1);
      _water.reset();
    });
  }

  // Play rinses are visual only. They never call ToothCare.wash.
  Future<void> _splash() async {
    if (_washing || _asleep) return;
    if (_bathing) _flow(false);
    setState(() {
      _inBed = false;
      _washing = true;
      _position = null;
    });
    try {
      if (!MediaQuery.disableAnimationsOf(context)) {
        await _water.forward().orCancel;
      }
      if (!mounted) return;
      setState(() {
        _washing = false;
        _polishing = false;
        _water.reset();
      });
    } on TickerCanceled {
      return;
    }
  }

  Future<void> _toggleSleep() async {
    if (_savingSleep || _washing || !_clean) return;
    final wake = _asleep;
    final overnight =
        !DateUtils.isSameDay(
          DateTime.parse(widget.slot.dateKey),
          DateTime.now(),
        );
    setState(() => _savingSleep = true);
    try {
      final saved = await ToothCare.setAsleep(widget.slot, !wake);
      if (!mounted || !saved) return;
      if (!MediaQuery.disableAnimationsOf(context)) {
        HapticFeedback.lightImpact();
      }
      if (wake && overnight) {
        Navigator.pop(context);
      } else {
        setState(() => _inBed = true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('save_failed'))));
      }
    } finally {
      if (mounted) setState(() => _savingSleep = false);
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
    if (_clean && _bed) {
      return SizedBox.square(
        dimension: side,
        child: BedtimeScene(
          asleep: _asleep,
          label: context.tr(_asleep ? 'care_wake' : 'care_sleep'),
          onToggle: _toggleSleep,
        ),
      );
    }
    // A fresh downward gesture pours water. The stroke that finished
    // brushing must not also complete the rinse.
    final canPour = !_washing && !_brushing && (_ready || _clean);
    final mood =
        _polishing
            ? ToothStatus.normal
            : _clean
            ? ToothStatus.happy
            : _progress > .44
            ? ToothStatus.normal
            : ToothStatus.sad;
    final board = Semantics(
      label: context.tr(
        _polishing
            ? 'care_polish_hint'
            : _clean
            ? 'wash_clean'
            : _ready
            ? 'wash_rinse'
            : 'wash_drag',
      ),
      value: _brushing ? '${(_progress * 100).floor()}%' : null,
      onTap:
          _brushing
              ? _accessibleStroke
              : canPour
              ? (_clean ? _splash : _wash)
              : null,
      child: GestureDetector(
        key: const ValueKey('wash-board'),
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onPanDown:
            !_brushing
                ? null
                : (d) => _move(d.localPosition, side, start: true),
        onPanUpdate: !_brushing ? null : (d) => _move(d.localPosition, side),
        onVerticalDragUpdate:
            !canPour
                ? null
                : (d) {
                  if (d.delta.dy > 0) {
                    _water.value = (_water.value + d.delta.dy / (side * .68))
                        .clamp(0.0, .95);
                  }
                },
        onVerticalDragEnd:
            !canPour
                ? null
                : (_) {
                  if (_water.value > .12) {
                    if (_clean) {
                      _splash();
                    } else {
                      _wash();
                    }
                  } else {
                    _water.reset();
                  }
                },
        onVerticalDragCancel: !canPour ? null : _water.reset,
        onTap: _clean && !_polishing ? _splash : null,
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
                  child: KeyedSubtree(
                    key: ValueKey(mood),
                    child: ToothFrame.wash.place(
                      mood.asset,
                      ToothFace(
                        status: mood,
                        clock: _clock,
                        bathing: _bathing || _washing,
                      ),
                    ),
                  ),
                ),
                builder:
                    (_, face) => CustomPaint(
                      foregroundPainter: WashEffects(
                        clock: _clock,
                        position: _position,
                        brushing: _brushing && !_washing,
                        rinse: _water.value,
                        clean:
                            _clean &&
                            !_polishing &&
                            !_washing &&
                            _water.value == 0,
                        started: _started,
                      ),
                      child: CustomPaint(
                        foregroundPainter:
                            _clean && !_polishing
                                ? null
                                : EnamelPainter(
                                  1,
                                  residue: _left,
                                  foamOnly: _polishing,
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
    return Stack(
      children: [
        board,
        if (canPour)
          Positioned.fill(
            child: ClipRect(
              child: HandShower(
                compact: true,
                onFlow: _flow,
                onRinsed: _ready ? (_clean ? _splash : _wash) : null,
              ),
            ),
          ),
      ],
    );
  }

  Widget _playControls(Color accent) {
    final busy = _savingSleep || _washing;
    Widget option(
      String key,
      IconData icon,
      Color color,
      VoidCallback? tap, {
      bool selected = false,
    }) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Material(
            color: selected ? color : color.withValues(alpha: .09),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              key: ValueKey(key),
              borderRadius: BorderRadius.circular(18),
              onTap: busy ? null : tap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 3,
                  vertical: 12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 28,
                      color: selected ? Colors.white : color,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr(key),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color:
                            selected ? Colors.white : const Color(0xff21315a),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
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

    final hint =
        _asleep
            ? 'care_dream'
            : _bed
            ? 'care_lamp'
            : _washing
            ? 'wash_rinsing'
            : _polishing
            ? (_ready ? 'wash_ready' : 'care_polish_hint')
            : 'care_choose';
    return Container(
      constraints: const BoxConstraints(maxWidth: 460),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Text(
            context.tr(hint),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xff354a76),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_asleep) ...[
                option(
                  'care_brush',
                  Icons.brush_rounded,
                  const Color(0xff008879),
                  _polish,
                  selected: _polishing && !_washing,
                ),
                option(
                  'care_water',
                  Icons.water_drop_rounded,
                  const Color(0xff126ae5),
                  _splash,
                  selected: _washing,
                ),
              ],
              if (_night)
                option(
                  _asleep
                      ? 'care_wake'
                      : _bed
                      ? 'care_sleep'
                      : 'care_bed',
                  _asleep
                      ? Icons.wb_sunny_rounded
                      : _bed
                      ? Icons.lightbulb_rounded
                      : Icons.bed_rounded,
                  const Color(0xff6545ca),
                  _bed
                      ? _toggleSleep
                      : () => setState(() {
                        if (_bathing) _flow(false);
                        _polishing = false;
                        _water.reset();
                        _inBed = true;
                      }),
                  selected: _bed,
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                minimumSize: const Size(0, 48),
              ),
              onPressed: busy ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.check_rounded),
              label: Text(context.tr('done')),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.care.canWash(widget.slot) && !_clean && !_washing) {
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
        _washing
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
                              _asleep
                                  ? 'care_goodnight'
                                  : _bed
                                  ? 'care_bed'
                                  : _clean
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
                        if (_earned && _clean && !_bed && !_polishing)
                          Text(
                            '+${ToothRewards.washCoins} ${context.tr('pet_coins')}  ·  +${ToothRewards.washCoins} XP',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        if (_clean)
                          _playControls(accent)
                        else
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
                                      _ready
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
                                      onPressed: _washing ? null : _wash,
                                      icon: const Icon(
                                        Icons.water_drop_rounded,
                                      ),
                                      label: Text(
                                        context.tr('wash_rinse'),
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
