import 'package:flutter/material.dart';
import 'package:smiley_toothy/ads/family_banner.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/service/hive_service.dart';

class BrushHistoryScreen extends StatefulWidget {
  const BrushHistoryScreen({super.key});

  @override
  State<BrushHistoryScreen> createState() => _BrushHistoryScreenState();
}

class _BrushHistoryScreenState extends State<BrushHistoryScreen> {
  late DateTime _appStart;
  late DateTime _today;
  late List<DateTime> _allDays;

  int _totalDays = 0;
  int _brushedDays = 0;
  int _partialDays = 0;
  int _missedDays = 0;
  int _totalSessions = 0;
  int _completedSessions = 0;
  int _currentStreak = 0;
  int _bestStreak = 0;

  final Map<String, _DayResult> _dayCache = {};

  @override
  void initState() {
    super.initState();
    _today    = DateTime.now();
    _appStart = HivService.getOrSetAppStartDate();
    _allDays  = _buildDays();
    _computeStats();
  }

  List<DateTime> _buildDays() {
    final start = DateTime(_appStart.year, _appStart.month, _appStart.day);
    final end   = DateTime(_today.year, _today.month, _today.day);
    final days  = <DateTime>[];
    DateTime cur = start;
    while (!cur.isAfter(end)) {
      days.add(cur);
      cur = cur.add(const Duration(days: 1));
    }
    return days;
  }

  String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  _DayResult _getDayResult(DateTime d) {
    final k = _key(d);
    if (_dayCache.containsKey(k)) return _dayCache[k]!;
    final schedules = HivService.peekSchedulesForDate(k);
    final enabled   = schedules.where((s) => s.isEnabled).toList();
    if (enabled.isEmpty) { _dayCache[k] = _DayResult.none;    return _DayResult.none; }
    final done = enabled.where((s) => s.isCompleted).length;
    final r = done == 0 ? _DayResult.missed
            : done == enabled.length ? _DayResult.full
            : _DayResult.partial;
    _dayCache[k] = r;
    return r;
  }

  void _computeStats() {
    int brushed = 0, partial = 0, missed = 0, totalS = 0, completedS = 0;
    int best = 0, cur = 0, streak = 0;

    for (final d in _allDays) {
      final k         = _key(d);
      final schedules = HivService.peekSchedulesForDate(k);
      final enabled   = schedules.where((s) => s.isEnabled).toList();
      if (enabled.isEmpty) { cur = 0; continue; }

      totalS     += enabled.length;
      completedS += enabled.where((s) => s.isCompleted).length;

      final r = _getDayResult(d);
      if (r == _DayResult.full)    { brushed++; cur++; if (cur > best) best = cur; }
      else if (r == _DayResult.partial) { partial++; cur = 0; }
      else                         { missed++;  cur = 0; }
    }

    for (int i = _allDays.length - 1; i >= 0; i--) {
      if (_getDayResult(_allDays[i]) != _DayResult.full) break;
      streak++;
    }

    setState(() {
      _totalDays         = _allDays.length;
      _brushedDays       = brushed;
      _partialDays       = partial;
      _missedDays        = missed;
      _totalSessions     = totalS;
      _completedSessions = completedS;
      _currentStreak     = streak;
      _bestStreak        = best;
    });
  }

  Map<String, List<DateTime>> _groupByMonth() {
    final map = <String, List<DateTime>>{};
    for (final d in _allDays) {
      final label = '${_monthName(d.month)} ${d.year}';
      map.putIfAbsent(label, () => []).add(d);
    }
    return map;
  }

  String _monthName(int m) => localization.date(DateTime(2000,m), 'MMMM');

  Color _dayColor(_DayResult r) {
    switch (r) {
      case _DayResult.full:    return Colors.greenAccent.shade400;
      case _DayResult.partial: return Colors.orangeAccent;
      case _DayResult.missed:  return Colors.redAccent.withValues(alpha: 0.8);
      case _DayResult.none:    return Colors.white.withValues(alpha: 0.08);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sw   = MediaQuery.of(context).size.width;
    final sh   = MediaQuery.of(context).size.height;
    final rate = _totalSessions == 0
        ? 0.0
        : (_completedSessions / _totalSessions).clamp(0.0, 1.0);
    final months = _groupByMonth();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [kMainBackgroundBlueNormal, kMainBackgroundBlueDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Header ──
              Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: sw * 0.04, vertical: sh * 0.015),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Icon(Icons.arrow_back,
                          color: Colors.white, size: sw * 0.07),
                    ),
                    SizedBox(width: sw * 0.03),
                    Expanded(child: Text(
                      localization.t('brush_history'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: sw * 0.058,
                        fontWeight: FontWeight.bold,
                      ),
                    )),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                      horizontal: sw * 0.04, vertical: sh * 0.01),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCompletionBar(sw, sh, rate),
                      SizedBox(height: sh * 0.012),
                      _buildStatBoxes(sw, sh),
                      SizedBox(height: sh * 0.015),
                      _buildStreakRow(sw, sh),
                      SizedBox(height: sh * 0.02),
                      _buildLegend(sw),
                      SizedBox(height: sh * 0.015),
                      ...months.entries.map(
                          (e) => _buildMonthBlock(e.key, e.value, sw, sh)),
                      SizedBox(height: sh * 0.04),
                    ],
                  ),
                ),
              ),
              const FamilyBanner(placement: AdPlacement.history),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompletionBar(double sw, double sh, double rate) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(sw * 0.04),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(localization.t('overall'),
                  style: TextStyle(
                      color: Colors.white70, fontSize: sw * 0.035)),
              Text('${(rate * 100).toInt()}%',
                  style: TextStyle(
                      color: Colors.greenAccent,
                      fontSize: sw * 0.045,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          SizedBox(height: sh * 0.01),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: rate,
              minHeight: sh * 0.014,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(
                rate >= 0.8
                    ? Colors.greenAccent
                    : rate >= 0.5
                        ? Colors.orangeAccent
                        : Colors.redAccent,
              ),
            ),
          ),
          SizedBox(height: sh * 0.008),
          Text(
            localization.format('sessions_done', {'done': _completedSessions, 'total': _totalSessions}),
            style: TextStyle(color: Colors.white54, fontSize: sw * 0.03),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBoxes(double sw, double sh) {
    return Row(
      children: [
        _StatBox(label: localization.t('total_days'), value: '$_totalDays',
            icon: Icons.calendar_month,
            color: Colors.blue.shade300, sw: sw, sh: sh),
        SizedBox(width: sw * 0.025),
        _StatBox(label: localization.t('brushed'), value: '$_brushedDays',
            icon: Icons.check_circle,
            color: Colors.greenAccent, sw: sw, sh: sh),
        SizedBox(width: sw * 0.025),
        _StatBox(label: localization.t('history_partial'), value: '$_partialDays',
            icon: Icons.remove_circle,
            color: Colors.orangeAccent, sw: sw, sh: sh),
        SizedBox(width: sw * 0.025),
        _StatBox(label: localization.t('history_missed'), value: '$_missedDays',
            icon: Icons.cancel,
            color: Colors.redAccent, sw: sw, sh: sh),
      ],
    );
  }

  Widget _buildStreakRow(double sw, double sh) {
    return Row(
      children: [
        Expanded(
          child: _StreakCard(
            label: localization.t('history_current'),
            value: _currentStreak,
            icon: Icons.local_fire_department,
            color: Colors.orangeAccent,
            sw: sw, sh: sh,
          ),
        ),
        SizedBox(width: sw * 0.03),
        Expanded(
          child: _StreakCard(
            label: localization.t('history_best'),
            value: _bestStreak,
            icon: Icons.emoji_events,
            color: kMainLoadingIndicatorYellowdark,
            sw: sw, sh: sh,
          ),
        ),
      ],
    );
  }

  Widget _buildLegend(double sw) {
    return Wrap(spacing: sw * 0.04, runSpacing: 8,
      children: [
        _LegendDot(color: Colors.greenAccent.shade400, label: localization.t('history_full'), sw: sw),
        _LegendDot(color: Colors.orangeAccent, label: localization.t('history_partial'), sw: sw),
        _LegendDot(color: Colors.redAccent, label: localization.t('history_missed'), sw: sw),
        _LegendDot(
            color: Colors.white.withValues(alpha: 0.2),
            label: localization.t('history_none'), sw: sw),
      ],
    );
  }

  Widget _buildMonthBlock(
      String label, List<DateTime> days, double sw, double sh) {
    final full    = days.where((d) => _getDayResult(d) == _DayResult.full).length;
    final partial = days.where((d) => _getDayResult(d) == _DayResult.partial).length;
    final missed  = days.where((d) => _getDayResult(d) == _DayResult.missed).length;

    final startWeekday = days.first.weekday % 7; // 0=Sun
    final cellSize = (sw - sw * 0.08 - sw * 0.08 - 6 * 6) / 7;

    return Container(
      margin: EdgeInsets.only(bottom: sh * 0.025),
      padding: EdgeInsets.all(sw * 0.04),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month title + mini stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text(label,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: sw * 0.042,
                      fontWeight: FontWeight.bold))),
              Row(
                children: [
                  _MiniStat(count: full,    color: Colors.greenAccent,  sw: sw),
                  SizedBox(width: sw * 0.02),
                  _MiniStat(count: partial, color: Colors.orangeAccent, sw: sw),
                  SizedBox(width: sw * 0.02),
                  _MiniStat(count: missed,  color: Colors.redAccent,    sw: sw),
                ],
              ),
            ],
          ),
          SizedBox(height: sh * 0.012),

          // Weekday headers
          Row(
            children: List.generate(7, (i) => localization.weekday(i, compact: true))
                .map((d) => SizedBox(
                      width: cellSize,
                      child: Text(d,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white38,
                              fontSize: sw * 0.028)),
                    ))
                .toList(),
          ),
          SizedBox(height: sh * 0.006),

          // Day grid
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ...List.generate(startWeekday,
                  (_) => SizedBox(width: cellSize, height: cellSize)),
              ...days.map((d) {
                final r       = _getDayResult(d);
                final isToday = _key(d) == _key(_today);
                return Tooltip(
                  message: '${d.day} $label — ${localization.t('history_${r.name}')}',
                  child: Container(
                    width: cellSize,
                    height: cellSize,
                    decoration: BoxDecoration(
                      color: _dayColor(r),
                      borderRadius: BorderRadius.circular(6),
                      border: isToday
                          ? Border.all(color: Colors.white, width: 2)
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        '${d.day}',
                        style: TextStyle(
                          color: Colors.white.withValues(
                              alpha: r == _DayResult.none ? 0.3 : 0.9),
                          fontSize: sw * 0.022,
                          fontWeight: isToday
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}

enum _DayResult { full, partial, missed, none }

class _StatBox extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  final double sw, sh;
  const _StatBox({required this.label, required this.value,
      required this.icon, required this.color,
      required this.sw, required this.sh});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: sh * 0.014),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: sw * 0.055),
            SizedBox(height: sh * 0.005),
            Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: sw * 0.048,
                    fontWeight: FontWeight.bold)),
            Text(label,
                style: TextStyle(
                    color: Colors.white54, fontSize: sw * 0.025)),
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final double sw, sh;
  const _StreakCard({required this.label, required this.value,
      required this.icon, required this.color,
      required this.sw, required this.sh});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(sw * 0.04),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: sw * 0.09),
          SizedBox(width: sw * 0.03),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(localization.format('day_count', {'n': value}),
                  style: TextStyle(
                      color: color,
                      fontSize: sw * 0.052,
                      fontWeight: FontWeight.bold)),
              Text(label,
                  style: TextStyle(
                      color: Colors.white60, fontSize: sw * 0.03)),
            ],
          )),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final double sw;
  const _LegendDot(
      {required this.color, required this.label, required this.sw});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: sw * 0.03,
          height: sw * 0.03,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(4)),
        ),
        SizedBox(width: sw * 0.015),
        Text(label,
            style:
                TextStyle(color: Colors.white60, fontSize: sw * 0.03)),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final int count;
  final Color color;
  final double sw;
  const _MiniStat(
      {required this.count, required this.color, required this.sw});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: sw * 0.02, vertical: sw * 0.005),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('$count',
          style: TextStyle(
              color: color,
              fontSize: sw * 0.03,
              fontWeight: FontWeight.bold)),
    );
  }
}
