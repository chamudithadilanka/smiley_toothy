import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../color_theme/profile_look.dart';
import '../../color_theme/smile_palette.dart';
import '../../custom_widgets/tooth_outfit.dart';
import '../../l10n/localization_service.dart';
import '../../service/tooth_care.dart';
import '../../service/tooth_rewards.dart';
import '../home_screen/widgets/animated_tooth.dart';
import '../calender_screen/calender_screen.dart';
import '../shop/tooth_shop_screen.dart';
import 'bedtime_scene.dart';
import 'care_builder.dart';
import 'room_art.dart';
import 'tooth_wash_screen.dart';

class PetRoom extends StatefulWidget {
  const PetRoom({super.key, required this.look, this.openCalendar});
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
    Offset(180, 49),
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
    duration: const Duration(milliseconds: 720),
  );
  late final _shower = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2100),
  );
  Treat? _treat;
  Offset? _drop;
  Timer? _reaction;
  bool _busy = false;
  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    final care = ToothCare.today();
    _room =
        care.asleep
            ? Activity.sleep
            : care.pending != null
            ? Activity.wash
            : Activity.play;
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
    _float.dispose();
    _bite.dispose();
    _shower.dispose();
    _reaction?.cancel();
    super.dispose();
  }

  void _switch(Activity next) {
    if (_room == next || _busy) return;
    _reaction?.cancel();
    _bite.reset();
    _shower.reset();
    setState(() {
      _room = next;
      _bursts.clear();
      _treat = null;
      _reaction = null;
    });
  }

  void _cheer({Treat? treat}) {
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

  void _feed(Treat treat, {Offset? drop}) {
    if (_bite.isAnimating ||
        _room != Activity.feed ||
        ToothCare.today().asleep) {
      return;
    }
    _drop = drop;
    _cheer(treat: treat);
  }

  Future<void> _save(Future<bool> Function() write) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await write();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('save_failed'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _sleep() {
    final care = ToothCare.today();
    final slot = care.friendSlot;
    if (slot != null && slot.title == 'Night') {
      _save(() => ToothCare.setAsleep(slot, !care.asleep));
    }
  }

  void _wash() {
    final care = ToothCare.today();
    final slot = care.pending ?? care.friendSlot;
    if (slot == null ||
        care.asleep ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    // Replace the activity picker so Done returns to the dashboard.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ToothWashScreen(slot: slot),
      ),
    );
  }

  void _pour() {
    final care = ToothCare.today();
    if (_room != Activity.wash || care.asleep) return;
    if (care.pending != null) {
      _wash();
    } else if (care.friendSlot != null) {
      if (!_reduced) _shower.forward(from: 0);
      _cheer();
    }
  }

  void _shop() {
    if (ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ToothShopScreen()));
    }
  }

  @override
  Widget build(BuildContext context) => CareBuilder(
    builder:
        (care) => ListenableBuilder(
          listenable: _rewards,
          builder: (context, _) => _layout(care, ToothRewards.read()),
        ),
  );

  Widget _layout(ToothCare care, ToothRewards rewards) {
    final room = care.asleep ? Activity.sleep : _room;
    final theme = rewards.theme.accent(widget.look);
    final accent =
        Color.lerp(room.color, theme, room == Activity.sleep ? .12 : .38)!;
    final night = room == Activity.sleep;
    final top =
        night
            ? const Color(0xff26265c)
            : Color.lerp(Colors.white, accent, .15)!;
    final ink = night ? Colors.white : const Color(0xff243358);
    return Scaffold(
      backgroundColor: top,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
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
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('room_title'),
                          style: TextStyle(
                            color: ink,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
                  const SizedBox(width: 4),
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
                    onPressed: _shop,
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final height = math.min(
                    box.maxWidth * 1.36,
                    math.max(292.0, box.maxHeight - 148),
                  );
                  return SingleChildScrollView(
                    child: Column(
                      children: [
                        AnimatedSwitcher(
                          duration:
                              _reduced
                                  ? Duration.zero
                                  : const Duration(milliseconds: 280),
                          child: SizedBox(
                            key: ValueKey(room),
                            height: height,
                            width: box.maxWidth,
                            child: ClipRect(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  RepaintBoundary(
                                    child: CustomPaint(
                                      painter: RoomArt(room, accent),
                                    ),
                                  ),
                                  FittedBox(
                                    fit: BoxFit.contain,
                                    alignment: Alignment.bottomCenter,
                                    child: SizedBox(
                                      width: 400,
                                      height: 470,
                                      child: _stage(care, rewards, room),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: double.infinity,
                          constraints: BoxConstraints(
                            minHeight: math.max(0, box.maxHeight - height),
                          ),
                          color: Colors.white,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.fromLTRB(15, 12, 15, 10),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: _controls(care, rewards, room, accent),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            ColoredBox(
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
          ],
        ),
      ),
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
    final bed = room == Activity.sleep && care.friendSlot?.title == 'Night';
    final joy = _reaction != null;
    final stage = PetStyle(
      hat: rewards.hat,
      stage: rewards.stage,
      child: AnimatedTooth(
        status: joy ? ToothStatus.happy : care.mood,
        plaque: care.plaque,
        look: widget.look,
        showEvolutionStars: false,
        onTap: () => _cheer(),
      ),
    );
    return Stack(
      children: [
        if (bed)
          Positioned(
            left: 26,
            top: 67,
            width: 348,
            height: 348,
            child: BedtimeScene(
              asleep: care.asleep,
              onToggle: _sleep,
              label: context.tr(care.asleep ? 'care_wake' : 'care_sleep'),
            ),
          )
        else
          Positioned(
            left: 51,
            top: room == Activity.feed ? 76 : 102,
            width: 298,
            height: 298,
            child:
                room == Activity.feed
                    ? Builder(
                      builder:
                          (target) => DragTarget<Treat>(
                            key: const ValueKey('hungry-tooth'),
                            onAcceptWithDetails: (data) {
                              final box =
                                  target.findRenderObject()! as RenderBox;
                              final center = data.offset + const Offset(36, 36);
                              _feed(
                                data.data,
                                drop:
                                    box.globalToLocal(center) +
                                    const Offset(51, 76),
                              );
                            },
                            builder:
                                (context, waiting, _) => AnimatedScale(
                                  duration:
                                      _reduced
                                          ? Duration.zero
                                          : const Duration(milliseconds: 160),
                                  scale: waiting.isEmpty ? 1 : 1.06,
                                  child: stage,
                                ),
                          ),
                    )
                    : stage,
          ),
        if (room == Activity.wash) ...[
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: ShowerArt(_shower)),
            ),
          ),
          if (care.pending != null || care.friendSlot != null)
            Positioned(
              left: 123,
              top: 20,
              width: 154,
              height: 66,
              child: Semantics(
                label: context.tr('care_water'),
                button: true,
                child: GestureDetector(
                  key: const ValueKey('shower-head'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _pour,
                ),
              ),
            ),
        ],
        if (room == Activity.play)
          for (int i = 0; i < _spots.length; i++)
            if (!_popped.contains(i))
              _bubble(i)
            else if (_bursts[i] case final p?)
              _burst(i, p),
        if (room == Activity.feed) ...[
          for (final food in Treat.values)
            Positioned(
              top: 367,
              left: 67 + food.index * 97.0,
              child: _food(food),
            ),
          if (_treat case final food? when !_reduced)
            AnimatedBuilder(
              animation: _bite,
              builder: (context, child) {
                final t = Curves.easeInOutCubic.transform(_bite.value);
                final start = _drop ?? Offset(103 + food.index * 97.0, 403);
                final pt =
                    Offset.lerp(start, const Offset(191, 239), t)! -
                    Offset(0, (_drop == null ? 52 : 8) * math.sin(math.pi * t));
                return Positioned(
                  left: pt.dx - 34,
                  top: pt.dy - 34,
                  child: IgnorePointer(
                    child: Transform.scale(scale: 1 - t * t, child: child),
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
    final playable = care.pending != null || care.friendSlot != null;
    final finished = _popped.length == _spots.length;
    final message = switch (room) {
      Activity.play => finished ? 'room_won' : 'room_pop',
      Activity.feed => _treat != null ? 'room_yum' : 'room_feed_hint',
      Activity.wash =>
        care.pending != null
            ? 'wash_invite'
            : playable
            ? (_reaction != null ? 'wash_clean' : 'room_shower')
            : 'wash_locked',
      Activity.sleep =>
        care.asleep
            ? 'care_goodnight'
            : canSleep
            ? 'care_lamp'
            : 'room_night_hint',
      Activity.style => 'pet_${rewards.hat.name}',
    };
    Widget action(String key, IconData icon, VoidCallback onTap) =>
        FilledButton.icon(
          key: ValueKey(key),
          onPressed: _busy ? null : onTap,
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            minimumSize: const Size(0, 46),
          ),
          icon: Icon(icon),
          label: Text(context.tr(key), textAlign: TextAlign.center),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.tr(message),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xff25325b),
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 10),
        if (room == Activity.play)
          if (finished)
            action(
              'room_again',
              Icons.replay_rounded,
              () => setState(() {
                _popped.clear();
                _bursts.clear();
              }),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < _spots.length; i++)
                  Padding(
                    padding: const EdgeInsets.all(3),
                    child: Icon(
                      i < _popped.length
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color:
                          i < _popped.length
                              ? const Color(0xffe74781)
                              : const Color(0xffc1c9df),
                      size: 24,
                    ),
                  ),
                const SizedBox(width: 8),
                Text(
                  '${_popped.length}/${_spots.length}',
                  style: TextStyle(fontWeight: FontWeight.w800, color: accent),
                ),
              ],
            )
        else if (room == Activity.feed)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final f in Treat.values)
                Flexible(
                  child: TextButton(
                    onPressed: () => _feed(f),
                    child: Text(
                      context.tr('room_${f.name}'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          )
        else if (room == Activity.wash && playable)
          action(
            care.pending == null ? 'wash_rinse' : 'wash_title',
            Icons.water_drop_rounded,
            _wash,
          )
        else if (room == Activity.sleep && canSleep)
          action(
            care.asleep ? 'care_wake' : 'care_sleep',
            care.asleep ? Icons.wb_sunny_rounded : Icons.bedtime_rounded,
            _sleep,
          )
        else if (room == Activity.sleep && care.pending?.title == 'Night')
          action('wash_title', Icons.water_drop_rounded, _wash)
        else if (room == Activity.style)
          _wardrobe(rewards, accent)
        else
          action('room_schedule', Icons.calendar_month_rounded, _schedule),
      ],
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
                      width: 68,
                      height: 68,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color:
                              rewards.hat == hat ? accent : Colors.transparent,
                          width: 2,
                        ),
                        color: accent.withValues(alpha: .08),
                      ),
                      child: PetStyle(
                        hat: hat,
                        stage: Growth.seed,
                        child: ToothOutfit(
                          look: widget.look,
                          asset: ToothStatus.normal.asset,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          IconButton.filledTonal(
            tooltip: context.tr('pet_shop'),
            onPressed: _shop,
            icon: const Icon(Icons.shopping_bag_rounded),
          ),
        ],
      ),
    );
  }
}
