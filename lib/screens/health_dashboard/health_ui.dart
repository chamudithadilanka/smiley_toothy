import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../color_theme/color_theme.dart';
import '../../l10n/localization_service.dart';
import '../../service/dental_health_service.dart';
import '../calender_screen/schedule_details_screen.dart';

const ink = Color(0xFF102956);
const muted = Color(0xFF526785);
const blue = Color(0xFF145EF0);
const mint = Color(0xFF008568);
const purple = Color(0xFF7951D5);
const amber = Color(0xFFB46204);
const heading = TextStyle(
  color: ink,
  fontSize: 17,
  fontFamily: 'Poppins',
  fontWeight: FontWeight.w700,
);
const detail = TextStyle(color: muted, fontSize: 13, height: 1.45);
const tileTitle = TextStyle(
  color: ink,
  fontSize: 15,
  fontWeight: FontWeight.w700,
);

String shortDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
Duration motion(BuildContext context, [int ms = 480]) =>
    Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : ms);

void message(BuildContext context, String key) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(context.tr(key))));
}

Future<void> openHealthPage(BuildContext context, Widget page) =>
    Navigator.push<void>(
      context,
      PageRouteBuilder(
        transitionDuration: motion(context, 300),
        reverseTransitionDuration: motion(context, 220),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder:
            (_, animation, _, child) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(.05, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
      ),
    );

class HealthPage extends StatefulWidget {
  const HealthPage({
    super.key,
    required this.title,
    required this.content,
    this.trackRoutine = false,
    this.refreshMinutes = false,
  });
  final String title;
  final List<Widget> Function(BuildContext) content;
  final bool trackRoutine, refreshMinutes;
  @override
  State<HealthPage> createState() => _HealthPageState();
}

class _HealthPageState extends State<HealthPage> with WidgetsBindingObserver {
  Timer? _timer;
  Listenable? _changes;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _watch();
  }

  void _watch() {
    _timer?.cancel();
    _changes?.removeListener(_changed);
    if (widget.trackRoutine) {
      _changes = DentalHealthService.changes..addListener(_changed);
    }
    if (widget.trackRoutine || widget.refreshMinutes) {
      final now = DateTime.now();
      final next =
          widget.refreshMinutes
              ? DateTime(now.year, now.month, now.day, now.hour, now.minute + 1)
              : DateTime(now.year, now.month, now.day + 1);
      _timer = Timer(next.difference(now), _refresh);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _refresh() {
    _watch();
    _changed();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _changes?.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final children = widget.content(context);
    return Scaffold(
      backgroundColor: kProfileBackground,
      appBar: AppBar(
        backgroundColor: kMainBackgroundBlueDark,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        leading: Center(
          child: IconButton.filledTonal(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: .18),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 21),
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        centerTitle: true,
        title: FittedBox(
          child: Text(
            context.tr(widget.title),
            style: heading.copyWith(color: Colors.white, fontSize: 19),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Stack(
            children: [
              const Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 144,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        kMainBackgroundBlueDark,
                        kMainBackgroundBlueNormal,
                        Color(0xFF43B6FF),
                      ],
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(38),
                    ),
                  ),
                ),
              ),
              Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 580),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, child) in children.indexed)
                        TweenAnimationBuilder<double>(
                          key: child.key,
                          duration: motion(context, 350 + 55 * i.clamp(0, 5)),
                          tween: Tween(begin: 0, end: 1),
                          curve: Curves.easeOutCubic,
                          builder:
                              (_, v, child) => Opacity(
                                opacity: v,
                                child: Transform.translate(
                                  offset: Offset(0, 14 * (1 - v)),
                                  child: child,
                                ),
                              ),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: child,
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
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.inset = 16});
  final Widget child;
  final double inset;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1017499B),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: EdgeInsets.all(inset), child: child),
    ),
  );
}

class HealthRow extends StatelessWidget {
  const HealthRow(
    this.icon,
    this.color,
    this.title, {
    super.key,
    this.subtitle,
    this.end,
    this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget? end;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: color.withValues(alpha: .10),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: tileTitle),
                if (subtitle != null) Text(subtitle!, style: detail),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (end != null)
            end!
          else if (onTap != null)
            const Icon(Icons.chevron_right_rounded, color: muted),
        ],
      ),
    ),
  );
}

class RoutineRows extends StatelessWidget {
  const RoutineRows(this.day, this.plan, {super.key});
  final RoutineDay day;
  final CarePlan plan;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final morning in [true, false]) _brush(context, morning),
      if (plan.includesFloss)
        _task(context, 'flossing', day.flossed, DentalHealthService.setFloss),
      if (plan.includesTongue)
        _task(
          context,
          'tongue_clean',
          day.tongue,
          DentalHealthService.setTongue,
        ),
    ],
  );

  Widget _brush(BuildContext context, bool morning) {
    final done = morning ? day.morning : day.night;
    final slot = DentalHealthService.slot(day.date, morning);
    return HealthRow(
      morning ? Icons.wb_sunny_rounded : Icons.nightlight_round,
      morning ? amber : purple,
      context.tr(morning ? 'morning_routine' : 'night_routine'),
      subtitle:
          done
              ? context.tr('done')
              : slot == null
              ? context.tr('open_routine')
              : localization.time(slot.time),
      end: done ? const Icon(Icons.check_circle_rounded, color: mint) : null,
      onTap:
          done
              ? null
              : () {
                final current =
                    slot ??
                    DentalHealthService.slot(day.date, morning, create: true)!;
                openHealthPage(
                  context,
                  ScheduleDetailsScreen(schedule: current),
                );
              },
    );
  }

  Widget _task(
    BuildContext context,
    String key,
    bool done,
    Future<void> Function(DateTime, bool) save,
  ) {
    Future<void> toggle() async {
      try {
        await save(day.date, !done);
      } catch (_) {
        if (context.mounted) message(context, 'health_save_error');
      }
    }

    return HealthRow(
      key == 'flossing'
          ? Icons.gesture_rounded
          : Icons.cleaning_services_rounded,
      mint,
      context.tr(key),
      onTap: toggle,
      end: Checkbox(value: done, activeColor: mint, onChanged: (_) => toggle()),
    );
  }
}
