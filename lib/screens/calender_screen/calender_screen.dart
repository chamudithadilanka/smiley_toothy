import 'package:flutter/material.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/screens/calender_screen/widgets/schedule_card.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_sidebar.dart';
import 'package:smiley_toothy/screens/calender_screen/widgets/add_custom_schedule_sheet.dart';

class CalenderScreen extends StatefulWidget {
  const CalenderScreen({super.key});

  @override
  State<CalenderScreen> createState() => _CalenderScreenState();
}

class _CalenderScreenState extends State<CalenderScreen> {
  final DateTime _today = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  late final ScrollController _scrollController;
  bool _isSidebarOpen = false;

  late final DateTime _appStartDate;
  late final List<DateTime> _allDays;
  String _visibleMonthLabel = '';

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _appStartDate = HivService.getOrSetAppStartDate();
    _allDays = _buildAllDays();
    _visibleMonthLabel = '${_getMonthName(_today)} ${_today.year}';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToTodayCenter();
      _setupScrollListener();
    });
  }

  List<DateTime> _buildAllDays() {
    final start = DateTime(
      _appStartDate.year,
      _appStartDate.month,
      _appStartDate.day,
    );
    final end = DateTime(_today.year, _today.month, _today.day);
    final days = <DateTime>[];
    DateTime curr = start;
    while (!curr.isAfter(end)) {
      days.add(curr);
      curr = curr.add(const Duration(days: 1));
    }
    return days;
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      final sw = MediaQuery.of(context).size.width;
      final itemWidth = sw * 0.148 + 8.0;
      final index = (_scrollController.offset / itemWidth).floor().clamp(
        0,
        _allDays.length - 1,
      );
      final label = '${_getMonthName(_allDays[index])} ${_allDays[index].year}';
      if (label != _visibleMonthLabel) {
        setState(() => _visibleMonthLabel = label);
      }
    });
  }

  void _scrollToTodayCenter() {
    if (!_scrollController.hasClients) return;
    final todayIndex = _allDays.indexWhere(
      (d) => _dateKey(d) == _dateKey(_today),
    );
    if (todayIndex < 0) return;
    final sw = MediaQuery.of(context).size.width;
    final itemWidth = sw * 0.148 + 8.0;
    final target = (todayIndex * itemWidth) - (sw / 2) + (sw * 0.148 / 2);
    final maxScroll = _scrollController.position.maxScrollExtent;
    _scrollController.jumpTo(target.clamp(0.0, maxScroll));
  }

  void _toggleSidebar() {
    setState(() => _isSidebarOpen = !_isSidebarOpen);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _getDayName(DateTime date) {
    const days = ['sun', 'mon', 'tue', 'wed', 'thur', 'fri', 'sat'];
    return days[date.weekday % 7];
  }

  String _getMonthName(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[date.month - 1];
  }

  bool _isSelected(DateTime date) => _dateKey(date) == _dateKey(_selectedDay);
  bool _isToday(DateTime date) => _dateKey(date) == _dateKey(_today);

  bool _isFuture(DateTime date) {
    final todayOnly = DateTime(_today.year, _today.month, _today.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    return dateOnly.isAfter(todayOnly);
  }

  bool _isPast(DateTime date) {
    final todayOnly = DateTime(_today.year, _today.month, _today.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    return dateOnly.isBefore(todayOnly);
  }

  _DayStatus _getDayStatus(DateTime date) {
    if (_isFuture(date)) return _DayStatus.none;
    final schedules = HivService.peekSchedulesForDate(_dateKey(date));
    if (schedules.isEmpty) return _DayStatus.none;
    final enabled = schedules.where((s) => s.isEnabled).toList();
    if (enabled.isEmpty) return _DayStatus.none;
    final completed = enabled.where((s) => s.isCompleted).toList();
    if (completed.isEmpty) return _DayStatus.none;
    if (completed.length == enabled.length) return _DayStatus.full;
    return _DayStatus.partial;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;
    final isTablet = mq.size.shortestSide >= 600;
    final topPad = mq.padding.top;

    final schedules = HivService.getSchedulesForDate(_dateKey(_selectedDay));

    final stripTopPad = topPad + sh * 0.012;
    final stripHeight = sh * 0.260;
    final dayCardWidth = sw * 0.148;
    final dayCardHeight = sh * 0.092;
    final dayStripHeight = sh * 0.100;
    final dayFontSize = sw * 0.030;
    final dayNumFontSize = sw * 0.048;
    final monthFontSize = isTablet ? sw * 0.036 : sw * 0.058;
    final badgeSize = sw * 0.048;

    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              // ── Top calendar strip ──
              AnimateOnOpen(
                delay: Duration.zero,
                child: Container(
                  width: double.infinity,
                  height: stripHeight,
                  padding: EdgeInsets.only(
                    top: stripTopPad,
                    left: sw * 0.040,
                    right: sw * 0.040,
                    bottom: sh * 0.024,
                  ),
                  color: kMainLoadingWhitContainerColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Month label + Add button ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Menu Button
                          GestureDetector(
                            onTap: _toggleSidebar,
                            child: Icon(
                              Icons.menu_rounded,
                              color: kMainBackgroundBlueDark,
                              size: sw * 0.060,
                            ),
                          ),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              transitionBuilder:
                                  (child, anim) => FadeTransition(
                                    opacity: anim,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, -0.3),
                                        end: Offset.zero,
                                      ).animate(anim),
                                      child: child,
                                    ),
                                  ),
                              child: Text(
                                _visibleMonthLabel,
                                key: ValueKey(_visibleMonthLabel),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: kMainBackgroundBlueDark,
                                  fontSize: monthFontSize,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          // ── Add button with heroTag ──
                          Hero(
                            tag: 'fab_add_schedule',
                            child: GestureDetector(
                              onTap: () {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder:
                                      (_) => AddCustomScheduleSheet(
                                        dateKey: _dateKey(_selectedDay),
                                        onScheduleAdded: () => setState(() {}),
                                      ),
                                );
                              },
                              child: Container(
                                width: sw * 0.096,
                                height: sw * 0.096,
                                decoration: BoxDecoration(
                                  color: kMainBackgroundBlueDark,
                                  borderRadius: BorderRadius.circular(
                                    sw * 0.030,
                                  ),
                                ),
                                child: Icon(
                                  Icons.add,
                                  color: Colors.white,
                                  size: sw * 0.054,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: sh * 0.035),

                      // ── Scrollable day strip ──
                      SizedBox(
                        height: dayStripHeight,
                        child: ListView.separated(
                          controller: _scrollController,
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: _allDays.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final date = _allDays[index];
                            final selected = _isSelected(date);
                            final today = _isToday(date);
                            final status = _getDayStatus(date);

                            final isFirstOfMonth = date.day == 1 && index != 0;

                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isFirstOfMonth) ...[
                                  _MonthDividerPill(
                                    label:
                                        _getMonthName(
                                          date,
                                        ).substring(0, 3).toUpperCase(),
                                    sw: sw,
                                    sh: sh,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                GestureDetector(
                                  onTap:
                                      () => setState(() => _selectedDay = date),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        width: dayCardWidth,
                                        height: dayCardHeight,
                                        decoration: BoxDecoration(
                                          color:
                                              selected
                                                  ? kMainBackgroundBlueDark
                                                  : kMainBackgroundBlueNormal
                                                      .withValues(alpha: 0.4),
                                          borderRadius: BorderRadius.circular(
                                            sw * 0.044,
                                          ),
                                          border: Border.all(
                                            color:
                                                selected
                                                    ? kMainBackgroundBlueNormal
                                                    : today
                                                    ? kMainBackgroundBlueDark
                                                        .withValues(alpha: 0.8)
                                                    : kMainBackgroundBlueNormal
                                                        .withValues(alpha: 0.4),
                                            width:
                                                today && !selected ? 2.0 : 1.5,
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              _getDayName(date),
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.85,
                                                ),
                                                fontSize: dayFontSize,
                                              ),
                                            ),
                                            SizedBox(height: sh * 0.006),
                                            Text(
                                              '${date.day}',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: dayNumFontSize,
                                                fontWeight:
                                                    selected || today
                                                        ? FontWeight.bold
                                                        : FontWeight.w400,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      // ── Status badge ──
                                      if (status != _DayStatus.none)
                                        Positioned(
                                          top: -sw * 0.014,
                                          right: -sw * 0.014,
                                          child: Container(
                                            width: badgeSize,
                                            height: badgeSize,
                                            decoration: BoxDecoration(
                                              color:
                                                  status == _DayStatus.full
                                                      ? Colors
                                                          .greenAccent
                                                          .shade400
                                                      : Colors.orangeAccent,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: Icon(
                                              status == _DayStatus.full
                                                  ? Icons.check
                                                  : Icons.remove,
                                              size: sw * 0.028,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Bottom schedule area with fixed height ──
              Container(
                width: double.infinity,
                height: sh * 0.65,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(40),
                    topRight: Radius.circular(40),
                  ),
                  gradient: RadialGradient(
                    colors: [
                      kMainBackgroundBlueNormal,
                      kMainBackgroundBlueDark,
                      kMainBackgroundBlueDark,
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    SizedBox(height: sh * 0.014),
                    Text(
                      localization.t('Schedule for today'),
                      style: TextStyle(
                        color: kMainLoadingWhitContainerColor,
                        fontSize: sw * 0.072,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${_selectedDay.day} ${_getMonthName(_selectedDay)} ${_selectedDay.year}',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: sw * 0.038,
                      ),
                    ),
                    SizedBox(height: sh * 0.010),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Padding(
                          padding: EdgeInsets.only(bottom: sh * 0.05),
                          child: _buildScheduleContent(schedules, sw, sh),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // ================= SIDEBAR OVERLAY =================
          if (_isSidebarOpen)
            GestureDetector(
              onTap: _toggleSidebar,
              child: Container(color: Colors.black.withValues(alpha: 0.5)),
            ),
          // ================= SIDEBAR =================
          if (_isSidebarOpen) HomeScreenSidebar(onClose: _toggleSidebar),
        ],
      ),
    );
  }

  Widget _buildScheduleContent(List schedules, double sw, double sh) {
    // ── FUTURE ──
    if (_isFuture(_selectedDay)) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: sh * 0.1),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock, color: Colors.orangeAccent, size: sw * 0.168),
              SizedBox(height: sh * 0.020),
              Text(
                'Future dates are locked 🔒',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: sw * 0.048,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ── PAST ──
    if (_isPast(_selectedDay)) {
      if (schedules.isEmpty) {
        return Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: sh * 0.1),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.sentiment_dissatisfied,
                  color: Colors.white54,
                  size: sw * 0.144,
                ),
                SizedBox(height: sh * 0.016),
                Text(
                  'No record for this day',
                  style: TextStyle(color: Colors.white70, fontSize: sw * 0.043),
                ),
              ],
            ),
          ),
        );
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: sw * 0.020),
            itemCount: schedules.length,
            itemBuilder: (_, i) {
              final schedule = schedules[i];
              final isDone = schedule.isCompleted;
              return Padding(
                padding: EdgeInsets.symmetric(vertical: sh * 0.009),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(height: sh * 0.015),
                    Stack(
                      children: [
                        Opacity(
                          opacity: isDone ? 0.80 : 0.55,
                          child: BrushingTimerCard(
                            schedule: schedule,
                            onChanged: () {},
                            forcePastDay: true,
                            heroTag:
                                'card_${_dateKey(_selectedDay)}_${schedule.title}',
                          ),
                        ),
                        Positioned(
                          top: sh * 0.014,
                          right: sw * 0.055,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: sw * 0.020,
                              vertical: sh * 0.004,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  isDone
                                      ? Colors.green.withValues(alpha: 0.85)
                                      : Colors.redAccent.withValues(
                                        alpha: 0.85,
                                      ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isDone ? Icons.check_circle : Icons.cancel,
                                  color: Colors.white,
                                  size: sw * 0.030,
                                ),
                                SizedBox(width: sw * 0.010),
                                Text(
                                  isDone ? 'Done ✅' : 'Missed ❌',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: sw * 0.028,
                                    fontWeight: FontWeight.w700,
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
              );
            },
          ),
          SizedBox(height: sh * 0.02),
        ],
      );
    }

    // ── TODAY ──
    if (schedules.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: sh * 0.1),
          child: Text(
            'No schedule for today',
            style: TextStyle(color: Colors.white70, fontSize: sw * 0.043),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: sw * 0.020),
          itemCount: schedules.length,
          itemBuilder:
              (_, i) => Padding(
                padding: EdgeInsets.symmetric(vertical: sh * 0.006),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(height: sh * 0.020),
                    BrushingTimerCard(
                      schedule: schedules[i],
                      onChanged: () => setState(() {}),
                      heroTag:
                          'card_${_dateKey(_selectedDay)}_${schedules[i].title}',
                    ),
                  ],
                ),
              ),
        ),
        SizedBox(height: sh * 0.02),
      ],
    );
  }
}

// ── Month divider pill between months in the strip ──
class _MonthDividerPill extends StatelessWidget {
  final String label;
  final double sw, sh;
  const _MonthDividerPill({
    required this.label,
    required this.sw,
    required this.sh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: sw * 0.090,
      height: sh * 0.092,
      decoration: BoxDecoration(
        color: kMainBackgroundBlueDark.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(sw * 0.030),
        border: Border.all(
          color: kMainBackgroundBlueDark.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Center(
        child: RotatedBox(
          quarterTurns: 3,
          child: Text(
            label,
            style: TextStyle(
              color: kMainBackgroundBlueDark,
              fontSize: sw * 0.022,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

enum _DayStatus { none, partial, full }
