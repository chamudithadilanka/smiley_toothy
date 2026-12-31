import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/utils/app_utils.dart';
import '../../notifications/notifications.dart';
import '../notification_screen/foreground_reminder.dart';
import '../notification_screen/missed_reminder_dialog.dart';
import '../../notifications/reminder_action.dart';
import '../../notifications/reminder_navigation.dart';
import 'package:flutter/services.dart';
import 'package:smiley_toothy/screens/calender_screen/calender_screen.dart';
import 'package:smiley_toothy/screens/home_screen/home_screen.dart';
import '../home_screen/widgets/home_tour.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/widgets/custom_bottum_nav_bar.dart';
import 'package:smiley_toothy/screens/profile_screen/profile_screen.dart';
import 'package:smiley_toothy/service/hive_service.dart';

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
  late final _opacity = _transition.drive(
    CurveTween(curve: tabTransitionCurve),
  );

  late final _profileChanges = HivService.profileChanges;
  late final _tour = HivService.homeTourPending ? HomeTourTargets() : null;
  late bool _showTour = _tour != null;
  late final _pages = List<Widget>.generate(3, _pageFor);

  Widget _pageFor(int index) {
    // Refresh data and translations on entry, keeping state within the day.
    final day = ValueKey(DateUtils.dateOnly(DateTime.now()));
    return switch (index) {
      0 => HomeScreen(
        key: day,
        tour: _tour,
        openCalendar: () => _onItemTapped(1),
        selectTab: _onItemTapped,
      ),
      1 => CalenderScreen(key: day, selectTab: _onItemTapped),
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
    _clock?.cancel();
    _banner.hide();
    _lifecycle.dispose();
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

  Timer? _clock;
  final _banner = ForegroundReminder();
  late final AppLifecycleListener _lifecycle;
  bool _checking = false;
  bool _popupOpen = false;
  String? _day;

  @override
  void initState() {
    super.initState();
    ReminderAction.pending.addListener(_onNotification);
    _lifecycle = AppLifecycleListener(
      onResume: _scheduleCheck,
      onInactive: _banner.hide,
      onPause: () => _clock?.cancel(),
    );
    _scheduleCheck();
  }

  void _scheduleCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkReminders();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _finishTour() {
    if (!_showTour) return;
    setState(() => _showTour = false);
    unawaited(
      HivService.finishHomeTour().catchError((Object error) {
        debugPrint('Could not save Home tour completion: $error');
      }),
    );
    _scheduleCheck();
  }

  void _onNotification() {
    if (ReminderAction.pending.value == null) return;
    _banner.hide();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_popupOpen) {
        Navigator.of(context).pop();
      } else {
        _openPending();
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _openPending() {
    final action = ReminderAction.pending.value;
    if (!mounted || action == null) return;
    ReminderAction.pending.value = null;
    if (!HivService.isRegistered()) return;
    if (action.dateKey == AppUtils.dateKey(DateTime.now())) {
      HivService.getSchedulesForDate(action.dateKey!);
    }
    final slot = reminderSlot(action);
    final reminder = slot == null ? null : BrushReminder.from(slot);
    if (reminder != null && !reminder.at.isAfter(DateTime.now())) {
      HivService.markPopupSeen(slot!.title, reminder.at);
    }
    openReminder(context, action);
  }

  Future<void> _checkReminders() async {
    if (!mounted) return;
    final now = DateTime.now();
    _clock?.cancel();
    final next = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 1,
    );
    _clock = Timer(next.difference(now), _checkReminders);
    if (_checking || _popupOpen || !HivService.isRegistered()) return;
    if (ReminderAction.pending.value != null) {
      _openPending();
      return;
    }
    if (_showTour) return;
    _checking = true;
    try {
      final key = AppUtils.dateKey(now);
      if (_day != key) {
        HivService.getSchedulesForDate(key);
        _day = key;
      }
      await Notifications.syncPastNotifications();
      if (!mounted ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          ReminderAction.pending.value != null) {
        return;
      }
      final reminder = BrushReminder.dueToday(now);
      if (reminder == null) return;
      if (!reminder.missedAt(now)) {
        _banner.check(
          context,
          reminder,
          now,
          ProfileLook.from(HivService.getUser()?.gender),
        );
        return;
      }
      if (ModalRoute.of(context)?.isCurrent != true) return;
      _popupOpen = true;
      final response = showMissedReminder(context, reminder);
      unawaited(
        HivService.markPopupSeen(reminder.action.session!, reminder.at),
      );
      final choice = await response;
      _popupOpen = false;
      if (!mounted) return;
      if (ReminderAction.pending.value != null) {
        _openPending();
      } else if (choice != null) {
        openReminder(
          context,
          ReminderAction.brush(
            key,
            reminder.action.session,
            edit: choice == MissedChoice.reschedule,
          ),
          startBrushing: choice == MissedChoice.brush,
        );
      }
    } catch (error) {
      debugPrint('Could not refresh reminders: $error');
    } finally {
      _checking = false;
      _popupOpen = false;
    }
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

    final dashboard = Scaffold(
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
      bottomNavigationBar: ListenableBuilder(
        listenable: _profileChanges,
        builder:
            (_, _) => CustomBottomNavBar(
              tour: _tour,
              theme: ToothRewards.read().theme,
              selectedIndex: _selectedIndex,
              onItemTapped: _onItemTapped,
              look: ProfileLook.from(HivService.getUser()?.gender),
            ),
      ),
    );
    if (_tour == null) return dashboard;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: _showTour,
          child: IgnorePointer(ignoring: _showTour, child: dashboard),
        ),
        if (_showTour)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration:
                MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 1050),
            curve: const Interval(.62, 1, curve: Curves.easeOut),
            builder:
                (_, opacity, child) => IgnorePointer(
                  ignoring: opacity == 0,
                  child: Opacity(opacity: opacity, child: child),
                ),
            child: HomeTour(targets: _tour, onFinish: _finishTour),
          ),
      ],
    );
  }
}
