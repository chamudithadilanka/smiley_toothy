import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../color_theme/profile_look.dart';
import '../../color_theme/smile_palette.dart';
import '../../custom_widgets/tooth_outfit.dart';
import '../../l10n/localization_service.dart';
import '../../models/schedule_model.dart';
import '../../service/tooth_care.dart';
import '../../service/tooth_rewards.dart';
import '../home_screen/widgets/animated_tooth.dart';
import '../home_screen/widgets/tooth_shop_icon.dart';
import '../calender_screen/calender_screen.dart';
import '../calender_screen/widgets/next_morning_button.dart';
import '../shop/tooth_shop_screen.dart';
import 'bedtime_scene.dart';
import 'bedroom_curtains.dart';
import 'care_builder.dart';
import 'care_sound.dart';
import 'food_corner.dart';
import 'hand_shower.dart';
import '../../ads/family_banner.dart';
import 'meal_reaction.dart';
import 'room_art.dart';
import 'room_meter.dart';
import 'wash_mat.dart';

class PetRoom extends StatefulWidget {
  const PetRoom({
    super.key,
    required this.look,
    this.openCalendar,
    this.washSlot,
  });
  final ScheduleModel? washSlot;
  final VoidCallback? openCalendar;
  final ProfileLook look;

  @override
  State<PetRoom> createState() => _PetRoomState();
}

class _PetRoomState extends State<PetRoom> with TickerProviderStateMixin {
  late final _rewards = ToothRewards.changes;
  late Activity _room;
  final _popped = <int>{};
  final _bursts = <int, Offset>{};
  static const _spots = [
    Offset(57, 107),
    Offset(142, 43),
    Offset(308, 142),
    Offset(67, 245),
    Offset(338, 285),
    Offset(122, 349),
  ];
  late final _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  late final _bite = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1550),
  );
  late final _peek = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  final _crunch = CareSound.bite();
  final _spray = CareSound.shower();
  final _voice = MoodSounds();
  late final AppLifecycleListener _lifecycle;
  bool _bathing = false;
  bool _curtainsClosed = false;
  bool _rinsing = false;
  WashSession? _wash;
  late final _water = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _bitten = false;
  Treat? _treat;
  MealReaction? _mealReaction;
  bool _nearMouth = false;
  late final _mealMotion = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener((status) {
    if (status == AnimationStatus.completed && !_nearMouth) {
      setState(() => _mealReaction = null);
    }
  });
  int _platePage = 0;
  // Hold the lips closed around the straw between the approach and release.
  late final _sip = _bite.drive(
    TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: .33), weight: 30),
      TweenSequenceItem(tween: ConstantTween(.33), weight: 50),
      TweenSequenceItem(tween: Tween(begin: .75, end: 1.0), weight: 20),
    ]),
  );
  Offset? _drop;
  Timer? _reaction;
  bool _busy = false;
  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _silence);
    _bite.addListener(_biteFrame);
    final care = ToothCare.today();
    _room =
        care.asleep
            ? Activity.sleep
            : widget.washSlot != null || care.pending != null
            ? Activity.wash
            : Activity.play;
    if (_room == Activity.wash) _spray.prepare();
    if (!care.asleep && care.mood != ToothStatus.normal) {
      _voice.react(happy: care.mood == ToothStatus.happy);
    }
  }

  void _biteFrame() {
    if (_bitten || _bite.value < .315 || _room != Activity.feed) return;
    _bitten = true;
    if (_bite.value < .5) {
      if (_treat?.isJuice != true) _crunch.play();
      HapticFeedback.selectionClick();
    }
  }

  void _silence() {
    _voice.stop();
    _bitten = true;
    _spray.stop();
    _crunch.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduced) {
      _float.reset();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _water.dispose();
    _float.dispose();
    _bite.dispose();
    _mealMotion.dispose();
    _peek.dispose();
    _lifecycle.dispose();
    _spray.dispose();
    _voice.dispose();
    _crunch.dispose();
    _reaction?.cancel();
    super.dispose();
  }

  void _switch(Activity next) {
    if (_room == next || _busy || _rinsing) return;
    if (_room == Activity.wash) _water.reset();
    _reaction?.cancel();
    _bite.reset();
    _mealMotion.reset();
    _mealReaction = null;
    _nearMouth = false;
    _peek.reset();
    _silence();
    if (next == Activity.feed) _crunch.prepare();
    if (next == Activity.wash) _spray.prepare();
    setState(() {
      _bathing = false;
      _room = next;
      _bursts.clear();
      _treat = null;
      _reaction = null;
    });
  }

  void _cheer({Treat? treat}) {
    if (_bite.isAnimating && treat == null) return;
    _reaction?.cancel();
    if (!_reduced) {
      if (treat != null) _bite.forward(from: 0);
      HapticFeedback.selectionClick();
    }
    setState(() {
      _treat = treat;
      _reaction = Timer(const Duration(milliseconds: 1700), () {
        if (mounted) {
          setState(() {
            _reaction = null;
            _treat = null;
          });
        }
      });
    });
  }

  void _openFridge() {
    if (_room != Activity.feed ||
        _busy ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _voice.stop();
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: const Color(0x99201c41),
      transitionDuration:
          _reduced ? Duration.zero : const Duration(milliseconds: 450),
      transitionBuilder: (_, _, _, child) => child,
      pageBuilder: (_, animation, _) => PickerWithBanner(
        placement: AdPlacement.fridge,
        child: FoodFridge(entrance: animation),
      ),
    );
  }

  static double _plateX(int index, int count) =>
      200 + (index - (count - 1) / 2) * 98;

  static const _pageSize = 3;
  int _lastPage(List<Treat> plate) => (plate.length - 1) ~/ _pageSize;
  List<Treat> _serving(List<Treat> plate) =>
      plate
          .skip(math.min(_platePage, _lastPage(plate)) * _pageSize)
          .take(_pageSize)
          .toList();

  Widget _plateArrow(bool next, int last) => Positioned(
    left: next ? 344 : 8,
    top: 379,
    width: 48,
    height: 48,
    child: IconButton.filled(
      key: ValueKey(next ? 'tray-next' : 'tray-previous'),
      tooltip:
          next
              ? MaterialLocalizations.of(context).nextPageTooltip
              : MaterialLocalizations.of(context).previousPageTooltip,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xff087e78),
        foregroundColor: Colors.white,
      ),
      onPressed:
          () => setState(() {
            _platePage = (_platePage + (next ? 1 : -1)) % (last + 1);
          }),
      icon: Icon(
        next ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
        size: 30,
      ),
    ),
  );

  void _reactToMeal(MealReaction reaction) {
    if (_mealReaction == reaction && _mealMotion.isAnimating) return;
    setState(() => _mealReaction = reaction);
    _mealMotion.duration = Duration(
      milliseconds:
          reaction == MealReaction.celebrate && !_reduced ? 3350 : 1850,
    );
    _mealMotion.forward(from: 0);
    if (reaction == MealReaction.celebrate) {
      _voice.react(happy: true);
    } else if (!_reduced) {
      HapticFeedback.selectionClick();
    }
  }

  void _endOffer() {
    _nearMouth = false;
    if (_mealMotion.isCompleted && _mealReaction != null) {
      setState(() => _mealReaction = null);
    }
  }

  Future<void> _feed(Treat treat, {Offset? drop}) async {
    if (_busy ||
        _bite.isAnimating ||
        _room != Activity.feed ||
        ToothCare.today().asleep) {
      return;
    }
    final now = DateTime.now();
    final rewards = ToothRewards.read();
    final plate = _serving(rewards.plate);
    if (!plate.contains(treat)) return;
    if (rewards.fullAt(now)) {
      _reactToMeal(MealReaction.decline);
      return;
    }
    final start =
        drop ?? Offset(_plateX(plate.indexOf(treat), plate.length), 403);
    final eaten = await _save(() => ToothRewards.feed(treat, at: now));
    if (!eaten || !mounted || _room != Activity.feed) return;
    _drop = start;
    _voice.stop();
    _bitten = false;
    _platePage = math.min(_platePage, _lastPage(ToothRewards.read().plate));
    if (_reduced && !treat.isJuice) _crunch.play();
    _cheer(treat: treat);
    if (ToothRewards.read().fullAt(now)) _reactToMeal(MealReaction.celebrate);
  }

  Future<bool> _save(Future<bool> Function() write) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      return await write();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('save_failed'))));
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _sleep() {
    final care = ToothCare.today();
    final slot = care.friendSlot;
    if (slot != null && slot.title == 'Night') {
      _silence();
      _save(() => ToothCare.setAsleep(slot, !care.asleep));
    }
  }

  void _flow(bool running) {
    if (!mounted || _room != Activity.wash || _rinsing) return;
    setState(() => _bathing = running);
    if (running) {
      _voice.stop();
      _spray.play();
      if (_wash?.idle == false && !_reduced) {
        _water.animateTo(1, duration: HandShower.sprayDuration);
      }
    } else {
      // A cancelled shower must not mark the routine clean.
      _water.reset();
      _spray.stop();
    }
  }

  Future<void> _rinse() async {
    final session = _wash;
    if (_rinsing ||
        _room != Activity.wash ||
        session == null ||
        !session.canRinse ||
        _busy) {
      return;
    }
    final fromShower = _bathing;
    setState(() {
      _bathing = false;
      _rinsing = true;
    });
    _voice.stop();
    if (!fromShower) _spray.play();
    try {
      if (!_reduced && !_water.isCompleted) await _water.forward().orCancel;
      if (!mounted || _wash != session) return;
      // A second brush on a clean tooth is play only. Revalidate the
      // pending schedule at the end of the actual rinse before awarding it.
      if (!session.clean && !await _save(() => ToothCare.wash(session.slot))) {
        return;
      }
      if (!mounted || _wash != session) return;
      session.finish();
      _voice.react(happy: true);
      if (!_reduced) HapticFeedback.lightImpact();
    } on TickerCanceled {
      return;
    } finally {
      if (mounted) {
        _spray.stop();
        _water.reset();
        setState(() => _rinsing = false);
      }
    }
  }

  void _shop() {
    if (ModalRoute.of(context)?.isCurrent == true) {
      _silence();
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ToothShopScreen()));
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_rinsing,
    child: CareBuilder(
      builder:
          (care) => ListenableBuilder(
            listenable: _rewards,
            builder: (context, _) => _layout(care, ToothRewards.read()),
          ),
    ),
  );

  Widget _layout(ToothCare care, ToothRewards rewards) {
    final activeSlot = care.pending ?? care.friendSlot;
    if (!identical(_wash?.slot, activeSlot) ||
        (_wash != null &&
            _wash!.clean != (care.friendSlot != null) &&
            !_rinsing)) {
      _wash =
          activeSlot == null
              ? null
              : WashSession(activeSlot, clean: care.friendSlot != null);
    }
    final room = care.asleep ? Activity.sleep : _room;
    final theme = rewards.theme.accent(widget.look);
    final accent =
        Color.lerp(room.color, theme, room == Activity.sleep ? .12 : .38)!;
    final night = room == Activity.sleep;
    final top =
        night
            ? const Color(0xff26265c)
            : room == Activity.feed
            ? const Color(0xffffdbb6)
            : Color.lerp(Colors.white, accent, .15)!;
    final ink = night ? Colors.white : const Color(0xff243358);
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 6),
      child: Row(
        children: [
          IconButton.filledTonal(
            key: const ValueKey('room-back'),
            tooltip: context.tr('back'),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: accent,
            ),
            icon: Icon(
              room == Activity.wash
                  ? Icons.close_rounded
                  : Icons.arrow_back_rounded,
            ),
            onPressed: _rinsing ? null : () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('room_title'),
                    style: TextStyle(
                      color: ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                  ),
                  Text(
                    localization.format('pet_level', {
                      'n': rewards.stage.index + 1,
                    }),
                    style: TextStyle(
                      color: ink.withValues(alpha: .8),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            key: const ValueKey('care-audio'),
            tooltip: context.tr(CareSound.muted ? 'care_unmute' : 'care_mute'),
            color: ink,
            icon: Icon(
              CareSound.muted
                  ? Icons.volume_off_rounded
                  : Icons.volume_up_rounded,
            ),
            onPressed: () {
              setState(() => CareSound.muted = !CareSound.muted);
              if (CareSound.muted) {
                _silence();
              } else if (_bathing || _rinsing) {
                _spray.play();
              }
            },
          ),
          ActionChip(
            avatar: const Icon(
              Icons.monetization_on_rounded,
              color: Color(0xffed9b11),
              size: 22,
            ),
            label: Text(
              '${rewards.coins}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xff694120),
              ),
            ),
            tooltip: context.tr('pet_shop'),
            backgroundColor: Colors.white,
            side: BorderSide.none,
            shape: const StadiumBorder(),
            onPressed: _rinsing ? null : _shop,
          ),
        ],
      ),
    );
    final controls = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: _controls(care, rewards, room, accent),
    );
    final safe = MediaQuery.paddingOf(context);
    final side = math.max(safe.left, safe.right);
    return Scaffold(
      backgroundColor: top,
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final wide =
                    box.maxWidth - 2 * side >= 600 &&
                    MediaQuery.orientationOf(context) == Orientation.landscape;
                const headerHeight = 59.0;
                const controlsHeight = 88.0;
                final toolbarHeight =
                    wide ? controlsHeight : headerHeight + controlsHeight;
                final insets = EdgeInsets.only(
                  left: side,
                  right: side,
                  top: safe.top + toolbarHeight,
                );
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness:
                        night ? Brightness.light : Brightness.dark,
                    statusBarBrightness:
                        night ? Brightness.dark : Brightness.light,
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedSwitcher(
                        duration:
                            _reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 280),
                        child: _scene(care, rewards, room, accent, insets),
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                top.withValues(alpha: .82),
                                top.withValues(alpha: .45),
                                top.withValues(alpha: 0),
                              ],
                              stops: const [0, .55, 1],
                            ),
                          ),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              side,
                              safe.top,
                              side,
                              0,
                            ),
                            child: SizedBox(
                              height: toolbarHeight,
                              child:
                                  wide
                                      ? Row(
                                        children: [
                                          Expanded(child: header),
                                          Expanded(child: controls),
                                        ],
                                      )
                                      : Column(
                                        children: [
                                          SizedBox(
                                            height: headerHeight,
                                            child: header,
                                          ),
                                          controls,
                                        ],
                                      ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            bottom: false,
            child: ColoredBox(
              color: Colors.white,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Divider(height: 1, color: Color(0xffedf0f8)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
                      child: Row(
                        children: [
                          for (final tab in Activity.values)
                            Expanded(child: _tab(tab, room, care.asleep)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scene(
    ToothCare care,
    ToothRewards rewards,
    Activity room,
    Color accent,
    EdgeInsets insets,
  ) {
    final stage = _stage(care, rewards, room);
    final fitted = FittedBox(
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      child: SizedBox(width: 400, height: 470, child: stage),
    );
    return Stack(
      key: ValueKey('background-${room.name}'),
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: RoomArt(room, accent, insets)),
        ),
        Padding(
          padding: insets,
          child: ClipRect(
            key: ValueKey(room),
            child: Stack(
              fit: StackFit.expand,
              children: [
                switch (room) {
                  Activity.sleep => BedroomCurtains(
                    closed: _curtainsClosed,
                    onToggle:
                        () =>
                            setState(() => _curtainsClosed = !_curtainsClosed),
                    child: fitted,
                  ),
                  Activity.wash => stage,
                  _ => fitted,
                },
                if (room == Activity.feed && _mealReaction != null)
                  IgnorePointer(
                    child: LayoutBuilder(
                      builder:
                          (context, box) => FittedBox(
                            fit: BoxFit.contain,
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: 400,
                              height: 470,
                              child: MealBubble(
                                reaction: _mealReaction!,
                                motion: _mealMotion,
                                compact: box.maxHeight < box.maxWidth * 1.27,
                              ),
                            ),
                          ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _tab(Activity tab, Activity room, bool sleeping) {
    final active = tab == room;
    final enabled = !sleeping || active;
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        key: ValueKey('room-${tab.name}'),
        borderRadius: BorderRadius.circular(18),
        onTap: enabled ? () => _switch(tab) : null,
        child: AnimatedContainer(
          duration:
              _reduced ? Duration.zero : const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color:
                active ? tab.color.withValues(alpha: .12) : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                tab.icon,
                size: 26,
                color: enabled ? tab.color : Colors.black26,
              ),
              const SizedBox(height: 5),
              Text(
                context.tr('room_${tab.name}'),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  color:
                      active
                          ? tab.color
                          : enabled
                          ? const Color(0xff354468)
                          : Colors.black38,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stage(ToothCare care, ToothRewards rewards, Activity room) {
    if (room == Activity.wash) {
      return PetStyle(
        hat: rewards.hat,
        stage: rewards.stage,
        child: WashMat(
          key: ObjectKey(_wash),
          session: _wash,
          look: widget.look,
          care: care,
          clock: _float,
          water: _water,
          bathing: _bathing,
          rinsing: _rinsing,
          onFlow: _flow,
          onRinse: _rinse,
          onChanged: () => setState(() {}),
        ),
      );
    }
    final serving = _serving(rewards.plate);
    final bed = room == Activity.sleep && care.friendSlot?.title == 'Night';
    final meal = room == Activity.feed ? _mealReaction : null;
    final joy = _reaction != null || _bathing || meal != null;
    const toothOrigin = Offset(51, 84);
    const fridgeBounds = Rect.fromLTWH(305, 137, 92, 190);
    final mood = joy ? ToothStatus.happy : care.mood;
    final mouth =
        toothOrigin +
        ToothFrame.game.point(
          ToothStatus.happy.asset,
          const Offset(140, 163),
          298,
        );
    final stage = PetStyle(
      hat: rewards.hat,
      stage: rewards.stage,
      child: AnimatedTooth(
        status: mood,
        frame: ToothFrame.game,
        bite:
            room != Activity.feed
                ? null
                : meal == MealReaction.decline
                ? const AlwaysStoppedAnimation(.75)
                : _treat?.isJuice == true
                ? _sip
                : _bite,
        bathing: _bathing,
        plaque: care.plaque,
        look: widget.look,
        showEvolutionStars: false,
        onTap: () {
          if (_bathing || _bite.isAnimating || meal != null) return;
          final sad = !joy && care.mood == ToothStatus.sad;
          _voice.react(happy: !sad);
          if (!sad) _cheer();
        },
      ),
    );
    return Stack(
      children: [
        if (room == Activity.feed)
          Positioned.fromRect(
            rect: fridgeBounds,
            child: FridgePreview(peek: _peek),
          ),
        if (room == Activity.feed && !_reduced)
          Positioned(
            left: 26,
            top: 118,
            width: 48,
            height: 36,
            child: RepaintBoundary(
              child: CustomPaint(painter: KitchenSteam(_float)),
            ),
          ),
        if (bed)
          Positioned(
            left: 26,
            top: 67,
            width: 348,
            height: 348,
            child: BedtimeScene(
              sheet: rewards.sheet,
              asleep: care.asleep,
              onToggle: _sleep,
              label: context.tr(care.asleep ? 'care_wake' : 'care_sleep'),
            ),
          )
        else
          Positioned(
            left: toothOrigin.dx,
            top: toothOrigin.dy,
            width: 298,
            height: 298,
            child:
                room == Activity.feed
                    ? Builder(
                      builder: (target) {
                        final full = rewards.fullAt(DateTime.now());
                        Offset foodCenter(DragTargetDetails<Treat> details) {
                          final box = target.findRenderObject()! as RenderBox;
                          final center = details.offset + const Offset(36, 36);
                          return box.globalToLocal(center) + toothOrigin;
                        }

                        return DragTarget<Treat>(
                          key: const ValueKey('hungry-tooth'),
                          onMove: (data) {
                            if (_nearMouth || _bite.isAnimating || !full) {
                              return;
                            }
                            if ((foodCenter(data) - mouth).distance < 76) {
                              _nearMouth = true;
                              _reactToMeal(MealReaction.decline);
                            }
                          },
                          onLeave: (_) => _endOffer(),
                          onAcceptWithDetails: (data) {
                            final declined = _nearMouth && full;
                            _endOffer();
                            if (!declined) {
                              _feed(data.data, drop: foodCenter(data));
                            }
                          },
                          builder:
                              (context, waiting, _) => MealMotion(
                                reaction: meal,
                                motion: _mealMotion,
                                child: stage,
                              ),
                        );
                      },
                    )
                    : stage,
          ),
        if (room == Activity.play)
          for (int i = 0; i < _spots.length; i++)
            if (!_popped.contains(i))
              _bubble(i)
            else if (_bursts[i] case final p?)
              _burst(i, p),
        if (room == Activity.feed) ...[
          Positioned.fromRect(
            rect: fridgeBounds,
            child: Semantics(
              button: true,
              label: context.tr('food_fridge'),
              child: GestureDetector(
                key: const ValueKey('fridge-door'),
                behavior: HitTestBehavior.opaque,
                onTap: _openFridge,
                dragStartBehavior: DragStartBehavior.down,
                onHorizontalDragUpdate: (d) {
                  _peek.value -= d.delta.dx / fridgeBounds.width;
                },
                onHorizontalDragEnd: (d) {
                  if (_peek.value > .36 || (d.primaryVelocity ?? 0) < -180) {
                    _openFridge();
                  }
                  _peek.reverse();
                },
                onHorizontalDragCancel: _peek.reverse,
              ),
            ),
          ),
          if (rewards.plate.length > _pageSize)
            for (final next in [false, true])
              _plateArrow(next, _lastPage(rewards.plate)),
          for (final food in serving)
            AnimatedPositioned(
              key: ValueKey(food),
              duration:
                  _reduced ? Duration.zero : const Duration(milliseconds: 300),
              curve: Curves.easeInOutCubic,
              top: 367,
              left: _plateX(serving.indexOf(food), serving.length) - 36,
              child: _food(food),
            ),
          if (rewards.plate.isEmpty && !_busy && _treat == null)
            Positioned(
              left: 164,
              top: 365,
              width: 72,
              height: 72,
              child: AddSnack(onTap: _openFridge, clock: _float),
            ),
          if (_treat case final food? when !_reduced)
            AnimatedBuilder(
              animation: _bite,
              builder: (context, child) {
                final progress = _bite.value;
                final t = Curves.easeInOutCubic.transform(
                  (progress / .28).clamp(0, 1),
                );
                final start = _drop ?? mouth;
                final target =
                    food.isJuice ? mouth + const Offset(0, 30) : mouth;
                final pt =
                    Offset.lerp(start, target, t)! -
                    Offset(
                      0,
                      (start.dy > 360 ? 52 : 8) * math.sin(math.pi * t),
                    );
                if (food.isJuice) {
                  final fill =
                      1 -
                      Curves.easeInOut.transform(
                        ((progress - .3) / .49).clamp(0, 1),
                      );
                  final shrink = Curves.easeInBack.transform(
                    ((progress - .8) / .18).clamp(0, 1),
                  );
                  return Positioned(
                    left: pt.dx - 36,
                    top: pt.dy - 36,
                    width: 72,
                    height: 72,
                    child: IgnorePointer(
                      child: Transform.scale(
                        scale: 1 - shrink,
                        child: CustomPaint(painter: FruitArt(food, fill: fill)),
                      ),
                    ),
                  );
                }
                final eaten = Curves.easeInOut.transform(
                  ((progress - .24) / .09).clamp(0, 1),
                );
                return Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      foregroundPainter: Crumbs(food, progress, mouth),
                      child: Stack(
                        children: [
                          if (eaten < 1)
                            Positioned(
                              left: pt.dx - 36,
                              top: pt.dy - 36,
                              child: Transform.rotate(
                                angle: (food.index % 3 - 1) * .45 * t,
                                child: Transform.scale(
                                  scale: (1 - .38 * t) * (1 - eaten),
                                  child: child,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
              child: _fruit(food),
            ),
        ],
      ],
    );
  }

  Offset _drift(int i) => Offset(
    7 * math.sin(2 * math.pi * _float.value + i),
    12 * math.cos(2 * math.pi * _float.value + i * 2),
  );

  Widget _burst(int i, Offset p) => Positioned(
    key: ValueKey('burst-$i'),
    left: p.dx - 40,
    top: p.dy - 40,
    width: 80,
    height: 80,
    child: IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOut,
        onEnd: () {
          if (mounted && _bursts[i] == p) setState(() => _bursts.remove(i));
        },
        builder:
            (_, t, _) => Opacity(
              opacity: 1 - t * t,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  for (int j = 0; j < 8; j++)
                    Transform.translate(
                      offset: Offset.fromDirection(
                        j * math.pi / 4,
                        12 + t * 24,
                      ),
                      child: Icon(
                        Icons.circle,
                        size: 9 - 5 * t,
                        color:
                            j.isEven ? Colors.white : const Color(0xff64dafa),
                      ),
                    ),
                ],
              ),
            ),
      ),
    ),
  );

  Widget _bubble(int i) {
    final p = _spots[i];
    return Positioned(
      left: p.dx - 32,
      top: p.dy - 32,
      child: AnimatedBuilder(
        animation: _float,
        builder:
            (_, child) => Transform.translate(offset: _drift(i), child: child),
        child: Semantics(
          label: context.tr('room_pop'),
          button: true,
          child: GestureDetector(
            key: ValueKey('bubble-$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (!_popped.add(i)) return;
              if (!_reduced) _bursts[i] = p + _drift(i);
              if (_popped.length == _spots.length) _voice.react(happy: true);
              _cheer();
            },
            child: SizedBox.square(
              dimension: 64,
              child: Center(
                child: Container(
                  width: i.isEven ? 54 : 45,
                  height: i.isEven ? 54 : 45,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 8,
                        color: Color(0x336d75c8),
                        offset: Offset(0, 4),
                      ),
                    ],
                    gradient: RadialGradient(
                      center: const Alignment(-.37, -.43),
                      radius: .82,
                      colors: [
                        Colors.white,
                        i.isEven
                            ? const Color(0x995fe8ff)
                            : const Color(0x99feb1e9),
                        const Color(0x779b9dff),
                        Colors.white,
                      ],
                    ),
                  ),
                  child: const Align(
                    alignment: Alignment(-.53, -.51),
                    child: Icon(Icons.circle, size: 10, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fruit(Treat food) => SizedBox.square(
    dimension: 72,
    child: CustomPaint(painter: FruitArt(food)),
  );

  Widget _food(Treat food) {
    final fruit = _fruit(food);
    return Semantics(
      button: true,
      label: context.tr('room_${food.name}'),
      child: Draggable<Treat>(
        data: food,
        maxSimultaneousDrags: 1,
        feedback: fruit,
        childWhenDragging: Opacity(opacity: .25, child: fruit),
        child: GestureDetector(
          key: ValueKey('snack-${food.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _feed(food),
          child: fruit,
        ),
      ),
    );
  }

  Widget _controls(
    ToothCare care,
    ToothRewards rewards,
    Activity room,
    Color accent,
  ) {
    final canSleep = care.friendSlot?.title == 'Night';
    final finished = _popped.length == _spots.length;
    final wash = _wash;
    final message = switch (room) {
      Activity.play => finished ? 'room_won' : 'room_pop',
      Activity.feed =>
        _treat?.isJuice == true
            ? 'room_sip'
            : _treat != null
            ? 'room_yum'
            : rewards.fullAt(DateTime.now())
            ? 'room_save_food'
            : rewards.plate.isEmpty
            ? 'food_empty'
            : 'room_feed_hint',
      Activity.wash =>
        _rinsing || (_bathing && wash?.idle == false)
            ? 'wash_rinsing'
            : _bathing && wash?.clean == true
            ? 'wash_clean'
            : wash?.message ?? 'wash_locked',
      Activity.sleep =>
        care.asleep
            ? 'care_goodnight'
            : canSleep
            ? 'care_lamp'
            : 'room_night_hint',
      Activity.style => 'pet_${rewards.hat.name}',
    };
    Widget action(
      String key,
      IconData icon,
      VoidCallback onTap, {
      String? buttonKey,
    }) => FilledButton(
      key: ValueKey(buttonKey ?? key),
      onPressed: _busy ? null : onTap,
      style: FilledButton.styleFrom(
        backgroundColor:
            room == Activity.feed ? const Color(0xff058071) : accent,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        minimumSize: const Size(0, 40),
        elevation: 0,
        side: const BorderSide(color: Colors.white70, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 19),
          const SizedBox(width: 5),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                context.tr(key),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
    final control = switch (room) {
      Activity.play when !finished => BubbleMeter(
        count: _popped.length,
        total: _spots.length,
        accent: accent,
      ),
      Activity.play => action(
        'room_again',
        Icons.replay_rounded,
        () => setState(() {
          _popped.clear();
          _bursts.clear();
        }),
      ),
      Activity.feed => action(
        'food_fridge',
        Icons.kitchen_rounded,
        _openFridge,
        buttonKey: 'fridge-button',
      ),
      Activity.wash when wash != null && wash.idle => Row(
        children: [
          if (canSleep) ...[
            NextMorningButton(
              night: care.friendSlot!,
              accent: accent,
              compact: true,
            ),
            IconButton.filledTonal(
              key: const ValueKey('care_bed'),
              tooltip: context.tr('care_sleep'),
              onPressed: () => _switch(Activity.sleep),
              icon: const Icon(Icons.bedtime_rounded),
            ),
          ],
          Expanded(
            child: action(
              'done',
              Icons.check_rounded,
              () => Navigator.pop(context),
            ),
          ),
        ],
      ),
      Activity.wash when wash != null => _scrubMeter(wash, accent),
      Activity.sleep when canSleep => action(
        care.asleep ? 'care_wake' : 'care_sleep',
        care.asleep ? Icons.wb_sunny_rounded : Icons.bedtime_rounded,
        _sleep,
      ),
      Activity.sleep when care.pending?.title == 'Night' => action(
        'wash_title',
        Icons.water_drop_rounded,
        () => _switch(Activity.wash),
      ),
      Activity.style => _wardrobe(rewards, accent),
      _ => action('room_schedule', Icons.calendar_month_rounded, _schedule),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 48,
            child: Row(
              children: [
                Expanded(
                  flex: 44,
                  child: RoomHealthMeter(
                    health: rewards.healthAt(DateTime.now()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(flex: 56, child: control),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: LayoutBuilder(
              builder:
                  (context, box) => FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: box.maxWidth),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            room == Activity.sleep
                                ? const Color(0xe626265c)
                                : const Color(0xe6ffffff),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        context.tr(message),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color:
                              room == Activity.sleep
                                  ? Colors.white
                                  : const Color(0xff25325b),
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scrubMeter(WashSession wash, Color accent) {
    final ready = wash.canRinse;
    return FilledButton(
      key: const ValueKey('wash_rinse'),
      onPressed: ready && !_rinsing && !_bathing ? _rinse : null,
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        disabledBackgroundColor: Colors.white,
        disabledForegroundColor: accent,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(0, 40),
      ),
      child: Row(
        children: [
          Icon(
            ready ? Icons.water_drop_rounded : Icons.cleaning_services_rounded,
            size: 19,
          ),
          const SizedBox(width: 6),
          Expanded(
            child:
                ready
                    ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(context.tr('wash_rinse')),
                    )
                    : LinearProgressIndicator(
                      value: wash.progress / 100,
                      minHeight: 9,
                      color: accent,
                      backgroundColor: accent.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(8),
                    ),
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 46),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('${wash.progress}%'),
            ),
          ),
        ],
      ),
    );
  }

  void _schedule() {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (widget.openCalendar != null) {
      Navigator.of(context).pop();
      widget.openCalendar!();
      return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CalenderScreen()));
  }

  Widget _wardrobe(ToothRewards rewards, Color accent) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final hat in Headwear.values.where(rewards.owns))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Semantics(
                selected: hat == rewards.hat,
                button: true,
                child: Tooltip(
                  message: context.tr('pet_${hat.name}'),
                  child: InkWell(
                    key: ValueKey('wear-${hat.name}'),
                    borderRadius: BorderRadius.circular(18),
                    onTap:
                        _busy
                            ? null
                            : () => _save(() => ToothRewards.equip(hat)),
                    child: Container(
                      width: 48,
                      height: 48,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color:
                              rewards.hat == hat ? accent : Colors.transparent,
                          width: 2,
                        ),
                        color: Colors.white.withValues(alpha: .86),
                      ),
                      child: PetStyle(
                        hat: hat,
                        stage: Growth.seed,
                        child: ToothOutfit(
                          look: widget.look,
                          asset: ToothStatus.normal.asset,
                          reserveHatSpace: true,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          IconButton(
            key: const ValueKey('wardrobe-shop'),
            tooltip: context.tr('pet_shop'),
            onPressed: _shop,
            padding: EdgeInsets.zero,
            iconSize: 42,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            icon: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
                gradient: RadialGradient(
                  center: const Alignment(-.32, -.52),
                  radius: .87,
                  colors: [
                    Color.lerp(accent, Colors.white, .78)!,
                    Color.lerp(accent, Colors.white, .24)!,
                    accent,
                    Color.lerp(accent, Colors.black, .22)!,
                  ],
                  stops: const [0, .54, .82, 1],
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: .45),
                    offset: const Offset(0, 2),
                    blurRadius: 3,
                  ),
                ],
              ),
              child: const Center(child: ShopBagIcon(size: 30)),
            ),
          ),
        ],
      ),
    );
  }
}
