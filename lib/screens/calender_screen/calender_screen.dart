import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/color_theme/smile_palette.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/screens/calender_screen/widgets/schedule_card.dart';
import 'package:smiley_toothy/screens/calender_screen/widgets/next_morning_button.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_sidebar.dart';
import 'package:smiley_toothy/screens/calender_screen/widgets/add_custom_schedule_sheet.dart';

class CalenderScreen extends StatefulWidget {
  const CalenderScreen({super.key, this.selectTab});
  final ValueChanged<int>? selectTab;

  @override
  State<CalenderScreen> createState() => _CalenderScreenState();
}

class _CalenderScreenState extends State<CalenderScreen> {
  late final _profileChanges = HivService.profileChanges;
  DateTime _today = DateTime.now();
  Timer? _midnight;
  late final AppLifecycleListener _lifecycle;
  DateTime _selectedDay = DateTime.now();
  late final ScrollController _scrollController;
  // The compact layout moves these subtrees into a shared scroll view.
  // Keep the horizontal position and any running card timers intact.
  final _headerKey = GlobalKey();
  final _cardsKey = GlobalKey();

  late final DateTime _appStartDate;
  late List<DateTime> _allDays;
  late DateTime _visibleMonth;
  String get _visibleMonthLabel => localization.date(_visibleMonth, 'MMMM y');

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _appStartDate = HivService.getOrSetAppStartDate();
    _allDays = _buildAllDays();
    _visibleMonth = _today;
    _lifecycle = AppLifecycleListener(onResume: _refreshDay);
    _refreshDay();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToTodayCenter();
      _setupScrollListener();
    });
  }

  void _refreshDay() {
    final now = DateTime.now();
    _midnight?.cancel();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(next.difference(now), _refreshDay);
    if (_isToday(now)) return;
    final followToday = _isToday(_selectedDay);
    setState(() {
      _today = now;
      _allDays = _buildAllDays();
      if (followToday) {
        _selectedDay = now;
        _visibleMonth = now;
      }
    });
    if (followToday) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToTodayCenter();
      });
    }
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

  double _dayFontSize(double width) => (width * 0.030).clamp(11.0, 16.0);

  double _dayWidth(MediaQueryData mq) {
    final width = mq.size.width;
    // Allow room for the four-letter weekday label and both borders.
    return math.max(
      width * 0.148,
      mq.textScaler.scale(_dayFontSize(width)) * 4 + 6,
    );
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      final itemWidth = _dayWidth(MediaQuery.of(context)) + 8.0;
      final index = (_scrollController.offset / itemWidth).floor().clamp(
        0,
        _allDays.length - 1,
      );
      final day = _allDays[index];
      if (day.month != _visibleMonth.month || day.year != _visibleMonth.year) {
        setState(() => _visibleMonth = day);
      }
    });
  }

  void _scrollToTodayCenter() {
    if (!_scrollController.hasClients) return;
    final todayIndex = _allDays.indexWhere(
      (d) => _dateKey(d) == _dateKey(_today),
    );
    if (todayIndex < 0) return;
    final mq = MediaQuery.of(context);
    final width = _dayWidth(mq);
    final target = todayIndex * (width + 8) - (mq.size.width - width) / 2;
    final maxScroll = _scrollController.position.maxScrollExtent;
    _scrollController.jumpTo(target.clamp(0.0, maxScroll));
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _getDayName(DateTime date) {
    return localization.weekday(date.weekday);
  }

  String _getMonthName(DateTime date) {
    return localization.date(date, 'MMMM');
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
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _profileChanges,
    builder:
        (context, _) =>
            _calendar(context, ProfileLook.from(HivService.getUser()?.gender)),
  );

  Widget _calendar(BuildContext context, ProfileLook look) {
    final theme = ToothRewards.read().theme;
    final custom = theme != SmileTheme.original;
    final accent = custom ? theme.accent(look) : look.calendarAccent;
    final tint = custom ? theme.colors(look)[1] : look.pink ? look.highlight : kMainBackgroundBlueNormal;
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;
    final isTablet = mq.size.shortestSide >= 600;
    final topPad = mq.padding.top;

    final schedules = HivService.getSchedulesForDate(_dateKey(_selectedDay));

    final stripTopPad = topPad + sh * 0.012;
    final dayCardWidth = _dayWidth(mq);
    final dayFontSize = _dayFontSize(sw);
    final dayNumFontSize = (sw * 0.048).clamp(16.0, 24.0);
    final dayTextHeight =
        mq.textScaler.scale(dayFontSize) + mq.textScaler.scale(dayNumFontSize);
    final dayCardHeight = math.max(
      sh * 0.092,
      dayTextHeight * 1.3 + sh * 0.006 + 16,
    );
    final dayStripHeight = dayCardHeight + sw * 0.028;
    final monthFontSize = math.min(28.0, isTablet ? sw * 0.036 : sw * 0.058);
    final badgeSize = sw * 0.048;

    return Scaffold(
      body: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // Keep the date picker pinned only when the schedule still has
              // room to scroll below it, including when the keyboard is up.
              final available = constraints.maxHeight - mq.padding.vertical;
              final compact =
                  available < math.max(420, mq.textScaler.scale(340));
              final header = AnimateOnOpen(
                key: _headerKey,
                delay: Duration.zero,
                child: Container(
                  width: double.infinity,
                  // The status bar and scaled text can exceed the usual height.
                  constraints: BoxConstraints(minHeight: sh * 0.26),
                  padding: EdgeInsets.only(
                    top: stripTopPad,
                    left: sw * 0.040,
                    right: sw * 0.040,
                    bottom: sh * 0.024,
                  ),
                  color: kMainLoadingWhitContainerColor,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Month label + Add button ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Menu Button
                          IconButton(
                            tooltip: context.tr('menu'),
                            onPressed: () => HomeScreenSidebar.open(
                              context,
                              currentTab: 1,
                              selectTab: widget.selectTab,
                            ),
                            icon: Icon(
                              Icons.menu_rounded,
                              color: accent,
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
                                  color: accent,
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
                                        look: look,
                                        dateKey: _dateKey(_selectedDay),
                                        onScheduleAdded: () => setState(() {}),
                                      ),
                                );
                              },
                              child: Container(
                                width: sw * 0.096,
                                height: sw * 0.096,
                                decoration: BoxDecoration(
                                  color: accent,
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
                            final dayInk =
                                custom && !selected ? accent : look.pink && !selected
                                    ? const Color(0xff8b245c)
                                    : Colors.white;
                            final today = _isToday(date);
                            final dayBorder =
                                selected
                                    ? (look.pink ? accent : tint)
                                    : today
                                    ? accent.withValues(alpha: .8)
                                    : tint.withValues(alpha: .4);
                            final status = _getDayStatus(date);

                            final isFirstOfMonth = date.day == 1 && index != 0;

                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isFirstOfMonth) ...[
                                  _MonthDividerPill(
                                    accent: accent,
                                    label:
                                        localization
                                            .date(date, 'MMM')
                                            .toUpperCase(),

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
                                      SizedBox(
                                        width: dayCardWidth,
                                        height: dayCardHeight,
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                selected
                                                    ? accent
                                                    : custom ? tint.withValues(alpha: .14) : look.pink
                                                    ? const Color(0xffffe6f2)
                                                    : tint.withValues(
                                                      alpha: 0.4,
                                                    ),
                                            borderRadius: BorderRadius.circular(
                                              sw * 0.044,
                                            ),
                                            border: Border.all(
                                              color: dayBorder,
                                              width:
                                                  today && !selected
                                                      ? 2.0
                                                      : 1.5,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                _getDayName(date),
                                                maxLines: 1,
                                                style: TextStyle(
                                                  height: 1.3,
                                                  color: dayInk.withValues(
                                                    alpha: 0.85,
                                                  ),
                                                  fontSize: dayFontSize,
                                                ),
                                              ),
                                              SizedBox(height: sh * 0.006),
                                              Text(
                                                '${date.day}',
                                                maxLines: 1,
                                                style: TextStyle(
                                                  height: 1.3,
                                                  color: dayInk,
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
              );

              final cards = Padding(
                key: _cardsKey,
                padding: EdgeInsets.only(bottom: mq.padding.bottom + 16),
                child: _buildScheduleContent(schedules, sw, sh, look, accent),
              );
              final schedule = Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(40),
                    topRight: Radius.circular(40),
                  ),
                  gradient: theme.calendar(look),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(height: sh * 0.014),
                    Text(
                      context.tr('Schedule for today'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: kMainLoadingWhitContainerColor,
                        fontSize: math.min(32.0, sw * 0.072),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${_selectedDay.day} ${_getMonthName(_selectedDay)} ${_selectedDay.year}',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: math.min(20.0, sw * 0.038),
                      ),
                    ),
                    SizedBox(height: sh * 0.010),
                    if (compact)
                      cards
                    else
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: cards,
                        ),
                      ),
                  ],
                ),
              );
              if (compact) {
                return SingleChildScrollView(
                  child: Column(children: [header, schedule]),
                );
              }
              return Column(children: [header, Expanded(child: schedule)]);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleContent(
    List<ScheduleModel> schedules,
    double sw,
    double sh,
    ProfileLook look,
    Color accent,
  ) {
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
                localization.t('future_locked'),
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
                  localization.t('no_record'),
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
                            look: look,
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
                                  isDone
                                      ? localization.t('done_check')
                                      : localization.t('missed_x'),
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
            localization.t('no_schedule'),
            style: TextStyle(color: Colors.white70, fontSize: sw * 0.043),
          ),
        ),
      );
    }

    final night = schedules.where((s) => s.title == 'Night').firstOrNull;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (night != null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sw * 0.058),
            child: NextMorningButton(night: night, accent: accent),
          ),
        ListView.builder(
          key: ValueKey(_dateKey(_selectedDay)),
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
                      look: look,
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
  final Color accent;
  final String label;
  final double sw, sh;
  const _MonthDividerPill({
    required this.accent,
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
        color: accent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(sw * 0.030),
        border: Border.all(color: accent.withValues(alpha: 0.3), width: 1),
      ),
      child: Center(
        child: RotatedBox(
          quarterTurns: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                color: accent,
                fontSize: sw * 0.022,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _DayStatus { none, partial, full }
