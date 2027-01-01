import 'dart:async';
import 'package:flutter/material.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/screens/calender_screen/schedule_details_screen.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import '../../../service/tooth_care.dart';
import '../../../service/dental_health_service.dart';
import 'brush_duration_picker.dart';
import '../../tooth_care/tooth_wash_screen.dart';
import '../../catch_up_screen/catch_up_screen.dart';

class BrushingTimerCard extends StatefulWidget {
  final ProfileLook look;
  final ScheduleModel schedule;
  final VoidCallback? onChanged;
  final bool forcePastDay;
  final String? heroTag;

  const BrushingTimerCard({
    super.key,
    required this.schedule,
    this.look = ProfileLook.classic,
    this.onChanged,
    this.forcePastDay = false,
    this.heroTag,
  });

  @override
  State<BrushingTimerCard> createState() => _BrushingTimerCardState();
}

class _BrushingTimerCardState extends State<BrushingTimerCard> {
  Timer? _timer;
  Timer? _timeCheckTimer;
  late int _totalSeconds;
  late int _remainingSeconds;
  bool _isRunning = false;

  bool get _isMorning => widget.schedule.title == 'Morning';
  bool get _isNight => widget.schedule.title == 'Night';
  bool get _isCustom => !_isMorning && !_isNight;

  Color get _cardColor {
    if (_isMorning) return const Color(0xFF4DC8F5);
    if (widget.look.pink) {
      if (_isNight) return const Color(0xff7137ba);
      return const Color(0xffa62788);
    }
    if (_isNight) return const Color(0xFF6C63FF);
    return const Color(0xFFFF6B9D);
  }

  Color get _cardFill {
    if (!_isCompleted) return _cardColor;
    // Keep the completed morning blue opaque over the pink calendar.
    if (_isMorning && widget.look.pink) return const Color(0xFF42AFE6);
    return _cardColor.withValues(alpha: 0.75);
  }

  Color get _shadowColor => _cardColor.withValues(alpha: 0.4);

  bool get _isCompleted => widget.schedule.isCompleted;

  bool get _isTimePassed {
    if (_isCompleted) return false;
    // Past day cards always show as missed
    if (widget.forcePastDay) return true;
    try {
      final rawTime = widget.schedule.time.trim();
      final spaceIdx = rawTime.lastIndexOf(' ');
      final timePart =
          spaceIdx != -1 ? rawTime.substring(0, spaceIdx).trim() : rawTime;
      final periodPart =
          spaceIdx != -1
              ? rawTime.substring(spaceIdx + 1).trim().toUpperCase()
              : '';
      final colonIdx = timePart.indexOf(':');
      int hour = int.parse(
        colonIdx != -1 ? timePart.substring(0, colonIdx) : timePart,
      );
      int minute = int.parse(
        colonIdx != -1 ? timePart.substring(colonIdx + 1) : '0',
      );
      final isPm = periodPart == 'PM';
      if (isPm && hour != 12) hour += 12;
      if (!isPm && hour == 12) hour = 0;
      hour = hour.clamp(0, 23);
      minute = minute.clamp(0, 59);
      final now = DateTime.now();
      final scheduledTime = DateTime(
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      return now.isAfter(scheduledTime);
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _totalSeconds = widget.schedule.durationMinutes * 60;
    _remainingSeconds = _isCompleted ? 0 : _totalSeconds;

    // Check every 30 seconds if time has passed, to update button state
    if (!_isCompleted && !widget.forcePastDay) {
      _timeCheckTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (!mounted) return;
        final wasMissed = _buttonState == _ButtonState.missed;
        final isNowMissed = _isTimePassed;
        if (wasMissed != isNowMissed) {
          setState(() {});
        }
      });
    }
  }

  @override
  void didUpdateWidget(BrushingTimerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isRunning &&
        !_isCompleted &&
        _totalSeconds != widget.schedule.durationMinutes * 60) {
      _resetTimer();
    }
  }

  void _resetTimer() {
    _totalSeconds = widget.schedule.durationMinutes * 60;
    _remainingSeconds = _totalSeconds;
  }

  void _startStop() {
    // Block all interaction on past day cards
    if (widget.forcePastDay) return;
    if (_isCompleted) {
      if (ToothCare.eligible(widget.schedule)) {
        openToothWash(context, widget.schedule);
      }
      return;
    }
    if (!_isRunning && _isTimePassed) {
      if (!_isCustom && widget.schedule.dateKey == AppUtils.dateKey(DateTime.now())) {
        Navigator.of(context).push(MaterialPageRoute<bool>(
          builder: (_) => CatchUpScreen(isMorning: _isMorning, dateKey: widget.schedule.dateKey),
        )).then((_) {
          if (!mounted) return;
          setState(() {});
          widget.onChanged?.call();
        });
      }
      return;
    }
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
    } else {
      if (_remainingSeconds == 0) _resetTimer();
      setState(() => _isRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (_isCompleted) {
          _timer?.cancel();
          setState(() => _isRunning = false);
          return;
        }
        if (_remainingSeconds > 0) setState(() => _remainingSeconds--);
        if (_remainingSeconds == 0) {
          _timer?.cancel();
          setState(() => _isRunning = false);
          _markCompleted();
        }
      });
    }
  }

  Future<void> _markCompleted() async {
    final slot = widget.schedule;
    if (slot.isCompleted) return;
    slot.isCompleted = true;
    try {
      if (slot.isInBox) await slot.save();
    } catch (_) {
      slot.isCompleted = false;
      if (!mounted) return;
      setState(_resetTimer);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localization.t('save_failed'))),
      );
      return;
    }
    unawaited(Notifications.finishRoutine(slot));
    if (slot.isInBox && (slot.title == 'Morning' || slot.title == 'Night')) {
      try {
        await DentalHealthService.recordBrushing(
          dateKey: slot.dateKey,
          isMorning: slot.title == 'Morning',
          durationSeconds: _totalSeconds,
        );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(localization.t('duration_save_failed'))),
          );
        }
      }
    }
    if (!mounted) return;
    AppUtils.playSound(AppConstants.soundCompleted);
    widget.onChanged?.call();
    setState(() {});
    if (ToothCare.eligible(slot)) {
      await openToothWash(context, slot);
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => Theme(
            data: Theme.of(context).copyWith(
              textTheme: Theme.of(context).textTheme.apply(
                bodyColor: Colors.white,
                displayColor: Colors.white,
              ),
            ),
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              backgroundColor: widget.look.calendarAccent,
              title: Text(
                '🎉 ${localization.t('great_job_excl')}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Text(
                '${localization.session(widget.schedule.title)} ${localization.t('brushing_completed')}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    localization.t('done'),
                    style: TextStyle(
                      color: _cardColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Future<void> _pickTime() async {
    if (_isCompleted || _isRunning || widget.forcePastDay) return;
    int hour = 8, minute = 0;
    try {
      final rawTime = widget.schedule.time.trim();
      final spaceIdx = rawTime.lastIndexOf(' ');
      final timePart =
          spaceIdx != -1 ? rawTime.substring(0, spaceIdx).trim() : rawTime;
      final periodPart =
          spaceIdx != -1
              ? rawTime.substring(spaceIdx + 1).trim().toUpperCase()
              : '';
      final colonIdx = timePart.indexOf(':');
      hour = int.parse(
        colonIdx != -1 ? timePart.substring(0, colonIdx) : timePart,
      );
      minute = int.parse(
        colonIdx != -1 ? timePart.substring(colonIdx + 1) : '0',
      );
      final isPm = periodPart == 'PM';
      if (isPm && hour != 12) hour += 12;
      if (!isPm && hour == 12) hour = 0;
      hour = hour.clamp(0, 23);
      minute = minute.clamp(0, 59);
    } catch (_) {
      // fallback to 08:00 if parsing fails
    }

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
      builder:
          (context, child) => Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.light(
                primary: _cardColor,
                onSurface: Colors.black,
              ),
            ),
            child: child!,
          ),
    );

    if (picked == null || !mounted) return;

    // Enforce morning/night range
    final h = picked.hour;
    final inRange = _isMorning ? (h >= 5 && h <= 11) : _isNight ? (h >= 18 && h <= 23) : true;
    if (!inRange) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isMorning
                ? localization.t('morning_range')
                : localization.t('night_range'),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    // ── Save new time ──
    if (widget.schedule.dateKey == AppUtils.dateKey(DateTime.now()) &&
        picked.compareTo(TimeOfDay.now()) <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localization.t('later_time'))),
      );
      return;
    }
    final newTimeStr = _formatTimeOfDay(picked);
    setState(() => widget.schedule.time = newTimeStr);
    HivService.updateSchedule(widget.schedule);

    // Refresh the scheduled brush reminders.
    try {
      await Notifications.scheduleDailyReminders();
    } catch (_) {
      if (!mounted) return;
      widget.onChanged?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localization.t('reminder_failed'))),
      );
      return;
    }
    if (!mounted) return;

    // Restart the time check timer for the new time
    _timeCheckTimer?.cancel();
    if (!_isCompleted && !widget.forcePastDay) {
      _timeCheckTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (!mounted) return;
        final wasMissed = _buttonState == _ButtonState.missed;
        final isNowMissed = _isTimePassed;
        if (wasMissed != isNowMissed) {
          setState(() {});
        }
      });
    }

    widget.onChanged?.call();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          localization.format('saved_time', {'time': localization.time(newTimeStr)}),

        ),
        backgroundColor: _cardColor.withValues(alpha: 0.95),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _deleteSchedule() {
    showDialog(
      context: context,
      builder:
          (_) => Theme(
            data: Theme.of(context).copyWith(
              textTheme: Theme.of(context).textTheme.apply(
                bodyColor: Colors.white,
                displayColor: Colors.white,
              ),
            ),
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              backgroundColor: widget.look.calendarAccent,
              title: Text(
                localization.t('delete'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Text(
                localization.format('delete_schedule', {'title': localization.session(widget.schedule.title)}),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    localization.t('cancel'),
                    style: TextStyle(
                      color: _cardColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    HivService.deleteSchedule(widget.schedule);
                    widget.onChanged?.call();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(localization.format('deleted_schedule', {'title': localization.session(widget.schedule.title)})),
                        backgroundColor: Colors.redAccent,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Text(
                    localization.t('delete'),
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final hourStr = hour.toString().padLeft(2, '0');
    return '$hourStr:$minute $period';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timeCheckTimer?.cancel();
    super.dispose();
  }

  String get _timerDisplay {
    final m = _remainingSeconds ~/ 60;
    final s = _remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')} : ${s.toString().padLeft(2, '0')}';
  }

  double get _progress =>
      _isCompleted
          ? 1.0
          : (_totalSeconds == 0 ? 0 : 1 - (_remainingSeconds / _totalSeconds));

  _ButtonState get _buttonState {
    if (_isCompleted) return _ButtonState.completed;
    if (_isRunning) return _ButtonState.running;
    if (_isTimePassed) return _ButtonState.missed;
    return _ButtonState.ready;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    final cardHeight = sh * 0.175;
    final iconSize = sw * 0.190;
    final iconLeft = -(sw * 0.048);
    final iconTop = -(sh * 0.030);
    final contentPadLeft = sw * 0.175;
    final contentPadRight = sw * 0.038;
    final badgeIconSize = sw * 0.028;
    final timerFontSize = sw * 0.068;
    final timeFontSize = sw * 0.036;
    final btnPadH = sw * 0.043;
    final btnPadV = sh * 0.007;
    final btnFontSize = sw * 0.031;
    final btnIconSize = sw * 0.034;
    final tickSize = sw * 0.062;
    final tickIconSize = sw * 0.038;

    return GestureDetector(
      onTap: () {
        if (_isRunning) _startStop();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ScheduleDetailsScreen(
              schedule: widget.schedule,
              onChanged: () {
                widget.onChanged?.call();
                if (mounted) {
                  setState(() {
                    if (_totalSeconds != widget.schedule.durationMinutes * 60) {
                      _resetTimer();
                    }
                  });
                }
              },
            ),
          ),
        ).then((_) {
          if (mounted) setState(() {});
        });
      },
      child: Hero(
      tag:
          widget.heroTag ??
          'brushing_card_${widget.schedule.dateKey}_${widget.schedule.title}',
      child: AnimateOnOpen(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
        child: Container(
          margin: EdgeInsets.symmetric(
            horizontal: sw * 0.038,
            vertical: sh * 0.009,
          ),
          constraints: BoxConstraints(minHeight: cardHeight),
          decoration: BoxDecoration(
            color: _cardFill,
            gradient: widget.look.pink && !_isMorning
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _isNight ? const Color(0xff9c68e7) : const Color(0xffe65bb2),
                      _cardColor,
                    ],
                  )
                : null,
            border: widget.look.pink && !_isMorning
                ? Border.all(color: Colors.white38, strokeAlign: BorderSide.strokeAlignOutside)
                : null,
            borderRadius: BorderRadius.circular(sw * 0.058),
            boxShadow: [
              BoxShadow(
                color:
                    _isCompleted
                        ? Colors.green.withValues(alpha: 0.3)
                        : _isTimePassed && !_isRunning
                        ? Colors.red.withValues(alpha: 0.3)
                        : _shadowColor,
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.passthrough,
            children: [
              // ── Icon pops out top-left ──
              Positioned(
                left: iconLeft,
                top: iconTop,
                child: Stack(
                  children: [
                    if (_isMorning || _isNight)
                      Image.asset(
                        _isMorning
                            ? 'assets/image/sun.png'
                            : 'assets/image/moon.png',
                        width: iconSize,
                        height: iconSize,
                      )
                    else
                      Container(
                        width: iconSize,
                        height: iconSize,
                        decoration: BoxDecoration(
                          color: _cardColor,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text('✨', style: TextStyle(fontSize: sw * 0.12)),
                        ),
                      ),
                    if (_isCompleted)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: tickSize,
                          height: tickSize,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check,
                            color: Colors.white,
                            size: tickIconSize,
                          ),
                        ),
                      ),
                    if (_isTimePassed && !_isRunning && !_isCompleted)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: tickSize,
                          height: tickSize,
                          decoration: const BoxDecoration(
                            color: Colors.redAccent,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close,
                            color: Colors.white,
                            size: tickIconSize,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
        
              // ── Card content ──
              Padding(
                padding: EdgeInsets.only(
                  left: contentPadLeft,
                  right: contentPadRight,
                  top: sh * 0.014,
                  bottom: sh * 0.014,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  spacing: 6,
                  children: [
                    // Row 1: Title + status badge
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(
                          _isCustom ? localization.session(widget.schedule.title) : localization.t('brushing_timer'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: sw * 0.031,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: EdgeInsets.symmetric(
                            horizontal: sw * 0.024,
                            vertical: sh * 0.003,
                          ),
                          decoration: BoxDecoration(
                            color: switch (_buttonState) {
                              _ButtonState.completed => Colors.green.withValues(
                                alpha: 0.85,
                              ),
                              _ButtonState.missed => Colors.red.withValues(
                                alpha: 0.85,
                              ),
                              _ButtonState.running => Colors.white.withValues(
                                alpha: 0.45,
                              ),
                              _ButtonState.ready => Colors.white.withValues(
                                alpha: 0.25,
                              ),
                            },
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                switch (_buttonState) {
                                  _ButtonState.completed => Icons.check_circle,
                                  _ButtonState.missed => Icons.access_time_filled,
                                  _ButtonState.running => Icons.circle,
                                  _ButtonState.ready => null,
                                },
                                color:
                                    _buttonState == _ButtonState.running
                                        ? Colors.greenAccent
                                        : Colors.white,
                                size: badgeIconSize,
                              ),
                              if (_buttonState != _ButtonState.ready)
                                SizedBox(width: sw * 0.007),
                              Flexible(
                                child: Text(
                                  switch (_buttonState) {
                                    _ButtonState.completed => localization.t('done'),
                                    _ButtonState.missed => localization.t('brushing_missed'),
                                    _ButtonState.running => localization.t('running'),
                                    _ButtonState.ready =>
                                      _isCustom
                                          ? localization.t('custom')
                                          : localization.session(widget.schedule.title),
                                  },
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: sw * 0.026,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
        
                    // Row 2: Timer display
                    BrushDurationPicker(
                      iconOnly: true,
                      schedule: widget.schedule,
                      enabled:
                          !_isRunning && !_isCompleted && !widget.forcePastDay,
                      onChanged: () {
                        setState(_resetTimer);
                        widget.onChanged?.call();
                      },
                      color: Colors.white,
                      child: Text(
                        _isCompleted ? '00 : 00' : _timerDisplay,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color:
                              _isCompleted
                                  ? Colors.white.withValues(alpha: 0.6)
                                  : Colors.white,
                          fontSize: timerFontSize,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
        
                    // Row 3: Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: _progress,
                        minHeight: sh * 0.007,
                        backgroundColor: Colors.white.withValues(alpha: 0.3),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          switch (_buttonState) {
                            _ButtonState.completed => Colors.greenAccent.shade400,
                            _ButtonState.missed => Colors.redAccent.withValues(
                              alpha: 0.7,
                            ),
                            _ => const Color(0xFFE8D44D),
                          },
                        ),
                      ),
                    ),
        
                    // Row 4: Time label + action buttons
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        GestureDetector(
                          onTap: _pickTime,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                localization.time(widget.schedule.time),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: timeFontSize,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1,
                                ),
                              ),
                              // Only show edit icon on today's cards
                              if (!_isCompleted &&
                                  !widget.forcePastDay) ...[ 
                                SizedBox(width: sw * 0.010),
                                Icon(
                                  Icons.edit,
                                  color: Colors.white.withValues(
                                    alpha: _isRunning ? 0.2 : 0.7,
                                  ),
                                  size: sw * 0.031,
                                ),
                              ],
                            ],
                          ),
                        ),
                        Wrap(
                          spacing: sw * 0.010,
                          runSpacing: 6,
                          children: [
                            // Delete button for custom schedules
                            if (_isCustom && !widget.forcePastDay)
                              GestureDetector(
                                onTap: _deleteSchedule,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: sw * 0.020,
                                    vertical: btnPadV,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.red.withValues(alpha: 0.4),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.delete,
                                        color: Colors.white,
                                        size: btnIconSize,
                                      ),
                                      SizedBox(width: sw * 0.008),
                                      Flexible(
                                        child: Text(
                                          localization.t('delete'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: btnFontSize,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            // Start/Stop button
                            GestureDetector(
                              onTap: _startStop,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                padding: EdgeInsets.symmetric(
                                  horizontal: btnPadH,
                                  vertical: btnPadV,
                                ),
                                decoration: BoxDecoration(
                                  color: switch (_buttonState) {
                                    _ButtonState.completed =>
                                    Colors.greenAccent.shade400,
                                    _ButtonState.missed => Colors.redAccent
                                        .withValues(alpha: 0.9),
                                    _ => Colors.white,
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: switch (_buttonState) {
                                        _ButtonState.completed => Colors.green
                                            .withValues(alpha: 0.4),
                                        _ButtonState.missed => Colors.red.withValues(
                                          alpha: 0.3,
                                        ),
                                        _ => Colors.transparent,
                                      },
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      switch (_buttonState) {
                                        _ButtonState.completed => Icons.check,
                                        _ButtonState.missed =>
                                          Icons.access_time_filled,
                                        _ButtonState.running => Icons.stop,
                                        _ButtonState.ready => Icons.play_arrow,
                                      },
                                      color: switch (_buttonState) {
                                        _ButtonState.completed ||
                                        _ButtonState.missed => Colors.white,
                                        _ => _cardColor,
                                      },
                                      size: btnIconSize,
                                    ),
                                    SizedBox(width: sw * 0.010),
                                    Flexible(
                                      child: Text(
                                        switch (_buttonState) {
                                          _ButtonState.completed => localization.t('done'),
                                          _ButtonState.missed => localization.t('brushing_missed'),
                                          _ButtonState.running => localization.t('pause'),
                                          _ButtonState.ready => localization.t('start_brushing'),
                                        },
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: switch (_buttonState) {
                                            _ButtonState.completed ||
                                            _ButtonState.missed => Colors.white,
                                            _ => _cardColor,
                                          },
                                          fontSize: btnFontSize,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

enum _ButtonState { ready, running, completed, missed }
