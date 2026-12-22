import 'dart:async';

import 'package:flutter/material.dart';
import '../../service/daily_checkin_service.dart';

/// Keeps either streak surface current without counting time in the background.
class DailyStreakBuilder extends StatefulWidget {
  const DailyStreakBuilder({super.key, required this.builder, this.onReward});

  final Widget Function(BuildContext, DailyStreak, Animation<double>) builder;
  final ValueChanged<int>? onReward;

  @override
  State<DailyStreakBuilder> createState() => _DailyStreakBuilderState();
}

class _DailyStreakBuilderState extends State<DailyStreakBuilder>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _changes = DailyCheckInService.changes;
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );
  Timer? _midnight;
  bool _visible = false;
  bool _resumed =
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.reset();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _refresh();
  }

  Future<void> _refresh() async {
    _midnight?.cancel();
    // Home stays mounted under other tabs. Opening the app on Calendar
    // still counts, but a hidden card should never play a reward sound.
    if (!_resumed) return;
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(tomorrow.difference(now), _refresh);
    final award = await DailyCheckInService.performDailyCheckIn(now: now);
    if (mounted && _visible && _resumed && award > 0) {
      widget.onReward?.call(award);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder:
        (context, _) =>
            widget.builder(context, DailyCheckInService.read(), _clock),
  );
}
