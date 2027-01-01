import 'dart:async';
import 'brushing_routine.dart';
import 'widgets/brushing_scene.dart';
import 'widgets/brush_duration_picker.dart';
import 'widgets/next_morning_button.dart';
import 'widgets/mouth_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/service/dental_health_service.dart';
import '../../service/tooth_care.dart';
import '../../service/hive_service.dart';
import '../tooth_care/care_builder.dart';
import '../tooth_care/tooth_wash_screen.dart';

part 'brushing_guide_screen.dart';

class ScheduleDetailsScreen extends StatefulWidget {
  const ScheduleDetailsScreen({
    super.key,
    required this.schedule,
    this.onChanged,
    this.openTimePicker = false,
    this.fromReminder = false,
    this.startImmediately = false,
  });
  final ScheduleModel schedule;
  final bool openTimePicker;
  final bool fromReminder;
  final bool startImmediately;
  final VoidCallback? onChanged;

  @override
  State<ScheduleDetailsScreen> createState() => _ScheduleDetailsScreenState();
}

class _ScheduleDetailsScreenState extends State<ScheduleDetailsScreen> {
  ScheduleModel get schedule => widget.schedule;
  bool get _night => schedule.title == 'Night';
  bool get _morning => schedule.title == 'Morning';
  bool get _done => schedule.isCompleted;
  int get _day => schedule.dateKey.compareTo(AppUtils.dateKey(DateTime.now()));
  bool _inGuide = false;
  bool _saving = false;
  Timer? _refresh;
  int? _expanded;

  TimeOfDay? get _time {
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$',
    ).firstMatch(schedule.time.trim().toUpperCase());
    if (match == null) return null;
    var hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    if (hour > 23 || minute > 59) return null;
    if (match[3] != null) hour = hour % 12 + (match[3] == 'PM' ? 12 : 0);
    return TimeOfDay(hour: hour, minute: minute);
  }

  bool get _missed {
    if (_done) return false;
    if (_day != 0) return _day < 0;
    // A notification often opens just after the alarm minute.
    if (widget.fromReminder) return false;
    final time = _time;
    return time != null && time.compareTo(TimeOfDay.now()) < 0;
  }

  @override
  void initState() {
    super.initState();
    if (widget.openTimePicker || widget.startImmediately) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.openTimePicker) {
          _changeTime();
        } else {
          _start();
        }
      });
    }
    _refresh = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!_inGuide && !_done) setState(() {});
    });
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (_inGuide || _done || _saving) return;
    if (_missed || _day != 0) {
      setState(() {});
      return;
    }
    setState(() => _inGuide = true);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder:
            (_) => _BrushingGuideScreen(
              steps: brushingRoutine(schedule),
              night: _night,
              onComplete: _complete,
              schedule: schedule,
            ),
      ),
    );
    if (mounted) setState(() => _inGuide = false);
  }

  Future<bool> _complete(int elapsed) async {
    if (_done) return true;
    schedule.isCompleted = true;
    if (schedule.isInBox) {
      try {
        await schedule.save();
      } catch (_) {
        schedule.isCompleted = false;
        return false;
      }
      if (_morning || _night) {
        try {
          await DentalHealthService.recordBrushing(
            dateKey: schedule.dateKey,
            isMorning: _morning,
            durationSeconds: elapsed,
          );
        } catch (_) {
          // Completion is already saved. Keep the session counted without
          // inventing a duration or prompting the user to brush again.
          _message(localization.t('duration_save_failed'));
        }
      }
      unawaited(Notifications.finishRoutine(schedule));
    }
    if (mounted) {
      setState(() {});
      widget.onChanged?.call();
    }
    return true;
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _changeTime() async {
    if (_saving || _done || _day < 0) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
      helpText:
          widget.openTimePicker
              ? '${localization.t('reschedule')} · ${_night || _morning ? localization.t(_night ? 'night_routine' : 'morning_routine') : schedule.title}'
              : localization.t('change_time'),
    );
    if (picked == null || !mounted || _done) return;
    if ((_morning && (picked.hour < 5 || picked.hour > 11)) ||
        (_night && picked.hour < 18)) {
      _message(
        '${localization.t(_night ? "night_routine" : "morning_routine")} · ${localization.time(_night ? "6:00 PM – 11:59 PM" : "5:00 AM – 11:59 AM")}',
      );
      return;
    }
    if (_day < 0 || (_day == 0 && picked.compareTo(TimeOfDay.now()) <= 0)) {
      _message(localization.t('later_time'));
      return;
    }
    final old = schedule.time;
    final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
    setState(() {
      _saving = true;
      schedule.time =
          '${hour.toString().padLeft(2, "0")}:${picked.minute.toString().padLeft(2, "0")} ${picked.period == DayPeriod.am ? "AM" : "PM"}';
    });
    try {
      if (schedule.isInBox) await schedule.save();
    } catch (_) {
      schedule.time = old;
      _message(localization.t('save_failed'));
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (mounted) widget.onChanged?.call();
    if (schedule.isInBox) {
      try {
        await Notifications.scheduleDailyReminders();
        if (widget.openTimePicker) {
          _message(
            '${localization.t('done')} · ${localization.time(schedule.time)}',
          );
        }
      } catch (_) {
        _message(localization.t('reminder_failed'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = brushingRoutine(schedule);
    final missed = _missed;
    final canEdit = !_done && _day >= 0;
    final ready = canEdit && !missed && _day == 0;
    final title =
        _night
            ? localization.t('night_routine')
            : _morning
            ? localization.t('morning_routine')
            : localization.session(schedule.title);
    final height = MediaQuery.sizeOf(context).height;
    final accent = routineBlue(_night);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: routinePaper,
      appBar: _routineBar(
        context,
        _night,
        title,
        dayIcon: _morning ? Icons.wb_sunny_rounded : null,
        trailing:
            canEdit
                ? IconButton(
                  tooltip: localization.t('change_time'),
                  icon: const Icon(Icons.edit_calendar_rounded),
                  onPressed: _saving ? null : _changeTime,
                )
                : null,
      ),
      body: SafeArea(
        top: false,
        bottom: !canEdit,
        child: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(
                height: (height * 0.262).clamp(148.0, 276.0),
                width: double.infinity,
                child: BrushingScene(
                  night: _night,
                  missed: missed,
                  done: _done,
                  paused: _inGuide,
                ),
              ),
              _Content(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_done || missed || _day != 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _done
                              ? localization.t('brushing_completed')
                              : missed
                              ? localization.t('brushing_missed')
                              : schedule.dateKey,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                _done
                                    ? const Color(0xff087464)
                                    : missed
                                    ? const Color(0xffb63c4c)
                                    : accent,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    if (_done && schedule.isInBox && (_morning || _night))
                      CareBuilder(
                        builder: (care) {
                          if (!care.canWash(schedule)) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: FilledButton.icon(
                              onPressed: () => openToothWash(context, schedule),
                              icon: const Icon(Icons.auto_awesome_rounded),
                              label: Text(context.tr('wash_title')),
                            ),
                          );
                        },
                      ),
                    if (_done && _night && _day == 0 && schedule.isInBox)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: NextMorningButton(night: schedule, accent: accent),
                      ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 22,
                      runSpacing: 6,
                      children: [
                        _Info(
                          Icons.schedule_rounded,
                          localization.time(schedule.time),
                          accent,
                        ),
                        BrushDurationPicker(
                          schedule: schedule,
                          enabled: canEdit && !_saving && !_inGuide,
                          color: accent,
                          onChanged: () {
                            setState(() {});
                            widget.onChanged?.call();
                          },
                          child: _Info(
                            Icons.timer_outlined,
                            brushTime(steps.last.end),
                            accent,
                          ),
                        ),
                        _Info(
                          Icons.checklist_rounded,
                          '${steps.length} ${localization.t("steps_count")}',
                          accent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      localization.t('brush_guide'),
                      style: const TextStyle(
                        color: routineInk,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final (i, step) in steps.indexed)
                            TweenAnimationBuilder<double>(
                              key: ValueKey(step.action),
                              duration:
                                  reduced
                                      ? Duration.zero
                                      : Duration(milliseconds: 340 + 55 * i),
                              tween: Tween(begin: 0, end: 1),
                              curve: Curves.easeOutCubic,
                              child: _StepRow(
                                step: step,
                                expanded: _expanded == i,
                                done: _done,
                                onTap:
                                    () => setState(
                                      () =>
                                          _expanded = _expanded == i ? null : i,
                                    ),
                              ),
                              builder:
                                  (_, t, child) => Opacity(
                                    opacity: t,
                                    child: Transform.translate(
                                      offset: Offset(0, 16 * (1 - t)),
                                      child: child,
                                    ),
                                  ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar:
          canEdit
              ? _Dock(
                child: _ActionButton(
                  label: localization.t(
                    ready ? 'start_brushing' : 'reschedule',
                  ),
                  icon:
                      ready
                          ? Icons.play_circle_fill_rounded
                          : Icons.edit_calendar_rounded,
                  color: accent,
                  onPressed:
                      _saving || _inGuide
                          ? null
                          : ready
                          ? _start
                          : _changeTime,
                ),
              )
              : null,
    );
  }
}

AppBar _routineBar(
  BuildContext context,
  bool night,
  String title, {
  IconData? dayIcon,
  Widget? trailing,
  VoidCallback? back,
}) {
  final titleIcon = night ? Icons.auto_awesome_rounded : dayIcon;
  final buttonStyle = IconButton.styleFrom(
    backgroundColor: Colors.white.withValues(alpha: 0.12),
    foregroundColor: Colors.white,
    side: BorderSide(
      color: night ? const Color(0x52d8d6ff) : const Color(0x66e2f6ff),
    ),
  );
  final label = Text(
    title,
    maxLines: 2,
    textAlign: TextAlign.center,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
  );
  return AppBar(
    backgroundColor: skyColor(night),
    flexibleSpace: DecoratedBox(
      decoration: BoxDecoration(gradient: routineHeaderGradient(night)),
      child: const SizedBox.expand(),
    ),
    foregroundColor: Colors.white,
    scrolledUnderElevation: 0,
    elevation: 0,
    centerTitle: true,
    toolbarHeight: 64,
    leadingWidth: 64,
    leading: Center(
      child: IconButton.filledTonal(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        style: buttonStyle,
        onPressed: back ?? () => Navigator.maybePop(context),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
    ),
    title:
        titleIcon != null
            ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  titleIcon,
                  size: 18,
                  color:
                      night ? const Color(0xffffe29a) : const Color(0xffffdf66),
                ),
                const SizedBox(width: 8),
                Flexible(child: label),
              ],
            )
            : label,
    actions: [
      if (trailing != null)
        IconButtonTheme(
          data: IconButtonThemeData(style: buttonStyle),
          child: trailing,
        ),
      // Keep wrapped titles centered when the action is hidden.
      SizedBox(width: trailing == null ? 64 : 8),
    ],
  );
}

class _Content extends StatelessWidget {
  const _Content({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: child,
      ),
    ),
  );
}

class _Info extends StatelessWidget {
  const _Info(this.icon, this.label, this.color);
  final IconData icon;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 19, color: color),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(
            color: routineInk,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    ],
  );
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.step,
    required this.done,
    required this.onTap,
    this.expanded,
    this.current = false,
  });
  final BrushStep step;
  final bool done, current;
  final bool? expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final action = step.action;
    final color = done ? const Color(0xff00896d) : action.color;
    final duration =
        MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 240);
    return Semantics(
      button: true,
      expanded: expanded,
      selected: current,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: current ? routinePaper : null,
            border: const Border(bottom: BorderSide(color: Color(0xffedf1f8))),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      done ? Icons.check_rounded : action.icon,
                      color: color,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      action.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: routineInk,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    brushTime(step.seconds),
                    style: const TextStyle(
                      color: routineMuted,
                      fontSize: 13,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (expanded == null)
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: routineMuted,
                    )
                  else
                    AnimatedRotation(
                      duration: duration,
                      turns: expanded! ? 0.5 : 0,
                      child: const Icon(
                        Icons.expand_more_rounded,
                        size: 20,
                        color: routineMuted,
                      ),
                    ),
                ],
              ),
              AnimatedSize(
                duration: duration,
                alignment: Alignment.topCenter,
                curve: Curves.easeOutCubic,
                child:
                    expanded == true
                        ? Padding(
                          padding: const EdgeInsets.fromLTRB(50, 6, 4, 4),
                          child: Text(
                            action.tip,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: routineMuted,
                            ),
                          ),
                        )
                        : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dock extends StatelessWidget {
  const _Dock({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: Color(0x100c3278),
          blurRadius: 22,
          offset: Offset(0, -5),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: SizedBox(
          width: double.infinity,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      minimumSize: const Size.fromHeight(56),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    onPressed: onPressed,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 25),
        const SizedBox(width: 9),
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
        ),
      ],
    ),
  );
}
