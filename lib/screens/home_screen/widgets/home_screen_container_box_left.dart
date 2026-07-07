import 'dart:async';
import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:intl/intl.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';

class HomeScreenContainerBoxLeft extends StatefulWidget {
  const HomeScreenContainerBoxLeft({super.key});

  @override
  State<HomeScreenContainerBoxLeft> createState() =>
      _HomeScreenContainerBoxLeftState();
}

class _HomeScreenContainerBoxLeftState
    extends State<HomeScreenContainerBoxLeft> {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  String _label = '';
  bool _allDone = false;

  @override
  void initState() {
    super.initState();
    _update();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _update();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  DateTime? _parseTime(String timeStr) {
    try {
      final raw = timeStr.trim();
      final spIdx = raw.lastIndexOf(' ');
      final timePart = spIdx != -1 ? raw.substring(0, spIdx).trim() : raw;
      final period =
          spIdx != -1 ? raw.substring(spIdx + 1).trim().toUpperCase() : '';
      final colIdx = timePart.indexOf(':');
      int h = int.parse(
        colIdx != -1 ? timePart.substring(0, colIdx) : timePart,
      );
      int m = int.parse(colIdx != -1 ? timePart.substring(colIdx + 1) : '0');
      if (period == 'PM' && h != 12) h += 12;
      if (period == 'AM' && h == 12) h = 0;
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, h, m);
    } catch (_) {
      return null;
    }
  }

  void _update() {
    final dateKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final schedules = HivService.getSchedulesForDate(dateKey);
    final now = DateTime.now();

    final pending =
        schedules.where((s) => s.isEnabled && !s.isCompleted).toList();

    if (pending.isEmpty) {
      _allDone = true;
      _label = "Next: Tomorrow Morning 🌅";
      final tomorrowMorning = DateTime(now.year, now.month, now.day + 1, 7, 0);
      setState(() {
        _remaining = tomorrowMorning.difference(now);
      });
      return;
    }

    _allDone = false;

    ScheduleModel? next;
    DateTime? nextTime;

    for (final s in pending) {
      final t = _parseTime(s.time);
      if (t == null) continue;
      if (t.isAfter(now)) {
        if (nextTime == null || t.isBefore(nextTime)) {
          next = s;
          nextTime = t;
        }
      }
    }

    if (next != null && nextTime != null) {
      setState(() {
        _label =
            next!.title == 'Morning' ? '☀️ Morning Brush' : '🌙 Night Brush';
        _remaining = nextTime!.difference(now);
      });
    } else {
      final tomorrowMorning = DateTime(now.year, now.month, now.day + 1, 7, 0);
      setState(() {
        _label = "Next: Tomorrow 🌅";
        _remaining = tomorrowMorning.difference(now);
        _allDone = true;
      });
    }
  }

  String _formatCountdown(Duration d) {
    if (d.isNegative || d.inSeconds <= 0) return "Now! 🦷";
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
    } else {
      return '${seconds}s';
    }
  }

  Color get _countdownColor {
    if (_allDone) return Colors.greenAccent.shade400;
    if (_remaining.inMinutes <= 10) return Colors.redAccent;
    if (_remaining.inMinutes <= 30) return Colors.orangeAccent;
    return kMainLoadingWhitContainerColor;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;

    return Container(
      width: sw * 0.430,
      // ✅ FIX 1: Replace fixed height with flexible constraints
      constraints: BoxConstraints(minHeight: sh * 0.100, maxHeight: sh * 0.140),
      decoration: BoxDecoration(
        border: Border.all(
          color:
              _allDone
                  ? Colors.greenAccent.withValues(alpha: 0.6)
                  : kMainLoadingWhitContainerColor,
          width: 3,
        ),
        borderRadius: BorderRadius.circular(10),
        color: kMainLoadingWhitContainerColor.withValues(alpha: 0.1),
        boxShadow: [
          BoxShadow(
            color:
                _allDone
                    ? Colors.greenAccent.withValues(alpha: 0.15)
                    : kMainLoadingWhitContainerColor.withValues(alpha: 0.15),
            blurRadius: 25,
            spreadRadius: 5,
            offset: const Offset(1, 1),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(sw * 0.02),
        child: Column(
          // ✅ FIX 4: mainAxisSize.min so outer Column doesn't demand excess height
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Title ──
            Text(
              "Time to Shine:",
              style: TextStyle(
                color: kMainLoadingWhitContainerColor,
                fontWeight: FontWeight.w600,
                fontSize: sw * 0.032,
              ),
            ),

            // ── Content row ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── Tooth image ──
                GestureDetector(
                  onTap: () => AppUtils.playSound(AppConstants.soundLovely),
                  child: Image.asset(
                    "assets/image/smile_teeth_with_brush.png",
                    width: sw * 0.17,
                    height: sh * 0.060,
                    fit: BoxFit.contain,
                  ),
                ),

                // ── Countdown info ──
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: sw * 0.02),
                    // ✅ FIX 2: Wrap in FittedBox so content scales down on small screens
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        // ✅ FIX 3: mainAxisSize.min + removed SizedBox(height:6)
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Session label e.g. "☀️ Morning Brush"
                          Text(
                            _label,
                            style: TextStyle(
                              color: kMainLoadingWhitContainerColor.withValues(
                                alpha: 0.75,
                              ),
                              fontSize: sw * 0.024,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),

                          // Countdown timer
                          Text(
                            _formatCountdown(_remaining),
                            style: TextStyle(
                              color: _countdownColor,
                              fontWeight: FontWeight.bold,
                              fontSize: sw * 0.040,
                            ),
                          ),

                          // ── Status chip ──
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  _allDone
                                      ? Colors.greenAccent.withValues(
                                        alpha: 0.2,
                                      )
                                      : _remaining.inMinutes <= 10
                                      ? Colors.redAccent.withValues(alpha: 0.2)
                                      : Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _allDone
                                  ? '✅ All done!'
                                  : _remaining.inSeconds <= 0
                                  ? '🦷 Brush now!'
                                  : '⏳ Upcoming',
                              style: TextStyle(
                                color:
                                    _allDone
                                        ? Colors.greenAccent.shade400
                                        : _remaining.inMinutes <= 10
                                        ? Colors.redAccent
                                        : kMainLoadingWhitContainerColor
                                            .withValues(alpha: 0.7),
                                fontSize: sw * 0.020,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          // ✅ FIX 3: Removed SizedBox(height: 6)
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
