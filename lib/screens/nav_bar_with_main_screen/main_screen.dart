import 'package:flutter/material.dart';
import '../../notifications/reminder_action.dart';
import '../../notifications/reminder_navigation.dart';
import 'package:flutter/services.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/screens/calender_screen/calender_screen.dart';
import 'package:smiley_toothy/screens/catch_up_screen/catch_up_screen.dart';
import 'package:smiley_toothy/screens/home_screen/home_screen.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/widgets/custom_bottum_nav_bar.dart';
import 'package:smiley_toothy/screens/profile_screen/profile_screen.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';

class MainScreenWithNavBar extends StatefulWidget {
  const MainScreenWithNavBar({super.key});

  @override
  State<MainScreenWithNavBar> createState() => _MainScreenWithNavBarState();
}

class _MainScreenWithNavBarState extends State<MainScreenWithNavBar>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  int? _previousIndex;
  late final _transition = AnimationController(
    vsync: this,
    duration: tabTransitionDuration,
    value: 1,
  );
  late final _opacity = _transition.drive(CurveTween(curve: tabTransitionCurve));

  late final _pages = List<Widget>.generate(3, _pageFor);

  Widget _pageFor(int index) {
    // Refresh data and translations on entry, keeping state within the day.
    final day = ValueKey(DateUtils.dateOnly(DateTime.now()));
    return switch (index) {
      0 => HomeScreen(key: day),
      1 => CalenderScreen(key: day),
      _ => const ProfileScreen(),
    };
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;
    final animate = !MediaQuery.disableAnimationsOf(context);
    final start = index == _previousIndex ? 1.0 - _transition.value : 0.0;
    setState(() {
      _previousIndex = animate ? _selectedIndex : null;
      _selectedIndex = index;
      _pages[index] = _pageFor(index);
    });
    if (animate) {
      _transition.forward(from: start).whenComplete(() {
        if (mounted) setState(() => _previousIndex = null);
      });
    } else {
      _transition.value = 1;
    }
  }

  @override
  void dispose() {
    ReminderAction.pending.removeListener(_onNotification);
    _transition.dispose();
    super.dispose();
  }

  Widget _tab(int index) {
    final selected = index == _selectedIndex;
    final visible = selected || index == _previousIndex;
    // Each tab keeps its own safe area, even while the next tab fades in.
    return Offstage(
      key: ValueKey(index),
      offstage: !visible,
      child: TickerMode(
        enabled: visible,
        child: IgnorePointer(
          ignoring: !selected,
          child: FadeTransition(
            opacity: selected ? _opacity : kAlwaysCompleteAnimation,
            child: ColoredBox(
              color: Colors.white,
              child: SafeArea(
                top: index != 2,
                bottom: false,
                child: _pages[index],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    ReminderAction.pending.addListener(_onNotification);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ReminderAction.pending.value == null) {
        _checkMissedSchedules();
      } else {
        _openPending();
      }
    });
  }

  void _onNotification() {
    if (ReminderAction.pending.value == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPending());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _openPending() {
    final action = ReminderAction.pending.value;
    if (!mounted || action == null) return;
    ReminderAction.pending.value = null;
    if (HivService.isRegistered()) openReminder(context, action);
  }

  void _checkMissedSchedules() {
    final now = DateTime.now();
    final todayKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final schedules = HivService.getSchedulesForDate(todayKey);

    for (final schedule in schedules) {
      if (!schedule.isEnabled || schedule.isCompleted) continue;

      // Parse the scheduled time
      final raw = schedule.time.trim();
      final spaceIdx = raw.lastIndexOf(' ');
      final timePart = spaceIdx != -1 ? raw.substring(0, spaceIdx).trim() : raw;
      final period =
          spaceIdx != -1
              ? raw.substring(spaceIdx + 1).trim().toUpperCase()
              : '';
      final colonIdx = timePart.indexOf(':');
      int hour = int.parse(
        colonIdx != -1 ? timePart.substring(0, colonIdx) : timePart,
      );
      int minute = int.parse(
        colonIdx != -1 ? timePart.substring(colonIdx + 1) : '0',
      );
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;

      final scheduledTime = DateTime(
        now.year,
        now.month,
        now.day,
        hour.clamp(0, 23),
        minute.clamp(0, 59),
      );

      // Check if more than 10 minutes past scheduled time
      final missedThreshold = scheduledTime.add(const Duration(minutes: 10));
      if (now.isAfter(missedThreshold)) {
        final isMorning = schedule.title == 'Morning';

        // Check if already shown today
        final shownKey = 'missed_shown_${schedule.title}_$todayKey';
        final alreadyShown = HivService.getBool(shownKey);
        if (alreadyShown) continue;

        HivService.setBool(shownKey, true);

        // Show in-app notification
        if (mounted) {
          _showMissedNotification(isMorning, todayKey, schedule.time);
        }
        break; // Show one at a time
      }
    }
  }

  void _showMissedNotification(
    bool isMorning,
    String dateKey,
    String scheduledTime,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _MissedBottomSheet(
        isMorning: isMorning,
        dateKey: dateKey,
        scheduledTime: scheduledTime,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            _selectedIndex == 2 ? Brightness.light : Brightness.dark,
      ),
    );

    return Scaffold(
      // extendBody lets the body go behind the nav bar — no gap
      extendBody: true,
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          for (var i = 0; i < _pages.length; i++)
            if (i != _selectedIndex) _tab(i),
          _tab(_selectedIndex),
        ],
      ),
      bottomNavigationBar: CustomBottomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }
}

class _MissedBottomSheet extends StatelessWidget {
  final bool isMorning;
  final String dateKey;
  final String scheduledTime;

  const _MissedBottomSheet({
    required this.isMorning,
    required this.dateKey,
    required this.scheduledTime,
  });

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Container(
      margin: EdgeInsets.fromLTRB(sw * 0.05, 0, sw * 0.05, sh * 0.05),
      padding: EdgeInsets.all(sw * 0.05),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            kMainBackgroundBlueNormal,
            kMainBackgroundBlueDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          SizedBox(height: sh * 0.02),

          // Icon
          Text(
            isMorning ? '☀️' : '🌙',
            style: TextStyle(fontSize: sw * 0.12),
          ),
          SizedBox(height: sh * 0.015),

          // Title
          Text(
            localization.t(isMorning ? 'missed_morning_brush' : 'missed_night_brush'),
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.055,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: sh * 0.01),

          // Subtitle
          Text(
            '${localization.t(isMorning ? 'scheduled_at' : 'scheduled_at_night')} ${localization.time(scheduledTime)}.\n${localization.t('what_would_you_like')}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: sw * 0.038,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: sh * 0.025),

          // Brush Now button
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  PremiumPageRoute(
                    page: CatchUpScreen(
                      isMorning: isMorning,
                      dateKey: dateKey,
                    ),
                  ),
                );
              },
              child: Container(
                padding: EdgeInsets.symmetric(vertical: sh * 0.018),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      kMainLoadingIndicatorYellowdark,
                      kMainLoadingIndicatorYellowdark.withValues(alpha: 0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: kMainLoadingIndicatorYellowdark
                          .withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.brush_rounded,
                      color: Colors.black,
                      size: sw * 0.05,
                    ),
                    SizedBox(width: sw * 0.02),
                    Text(
                      localization.t('brush_now'),
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: sw * 0.045,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SizedBox(height: sh * 0.012),

          // Dismiss button
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: sh * 0.016),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Text(
                  localization.t('dismiss'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w500,
                    fontSize: sw * 0.04,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
