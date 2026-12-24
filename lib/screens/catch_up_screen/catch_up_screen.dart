import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import '../tooth_care/tooth_wash_screen.dart';

class CatchUpScreen extends StatefulWidget {
  final bool isMorning;
  final String? dateKey;

  const CatchUpScreen({
    super.key,
    this.isMorning = true,
    this.dateKey,
  });

  @override
  State<CatchUpScreen> createState() => _CatchUpScreenState();
}

class _CatchUpScreenState extends State<CatchUpScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  bool _brushCompleted = false;
  bool _isRescheduleLoading = false;
  bool _isBrushLoading = false;

  String get _dateKey {
    if (widget.dateKey != null) return widget.dateKey!;
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _markBrushComplete() async {
    if (_isBrushLoading || _brushCompleted) return;
    setState(() => _isBrushLoading = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    // Mark the schedule as completed
    final schedules = HivService.getSchedulesForDate(_dateKey);
    final target = schedules.firstWhere(
      (s) => s.title == (widget.isMorning ? 'Morning' : 'Night'),
      orElse: () => ScheduleModel(
        title: widget.isMorning ? 'Morning' : 'Night',
        time: widget.isMorning ? '07:00 AM' : '09:00 PM',
        durationMinutes: 2,
        isEnabled: true,
        dateKey: _dateKey,
      ),
    );
    final wasDone = target.isCompleted;
    target.isCompleted = true;
    try {
      if (target.isInBox) {
        await target.save();
      } else {
        await HivService.scheduleBox.add(target);
      }
    } catch (_) {
      target.isCompleted = wasDone;
      if (!mounted) return;
      setState(() => _isBrushLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localization.t('save_failed'))),
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _isBrushLoading = false;
      _brushCompleted = true;
    });
    AppUtils.playSound('assets/sounds/success.mp3');
    _animationController.forward();

    await Notifications.finishRoutine(target);
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    await openToothWash(context, target);
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _reschedule() async {
    final initialHour = widget.isMorning ? 7 : 21;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: 0),
      helpText: widget.isMorning ? localization.t('reschedule_morning') : localization.t('reschedule_night'),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: kMainLoadingIndicatorYellowdark,
            onPrimary: Colors.white,
            surface: const Color(0xFF1A237E),
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final day = _dateKey.compareTo(AppUtils.dateKey(DateTime.now()));
    if (day < 0 || (day == 0 && picked.compareTo(TimeOfDay.now()) <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localization.t('later_time'))),
      );
      return;
    }

    // Validate range
    final h = picked.hour;
    final inRange =
        widget.isMorning ? (h >= 5 && h <= 11) : (h >= 18 && h <= 23);
    if (!inRange) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isMorning
                ? localization.t('morning_range')
                : localization.t('night_range'),
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isRescheduleLoading = true);
    await Future.delayed(const Duration(milliseconds: 600));

    // Update schedule time
    final schedules = HivService.getSchedulesForDate(_dateKey);
    final target = schedules.firstWhere(
      (s) => s.title == (widget.isMorning ? 'Morning' : 'Night'),
      orElse: () => ScheduleModel(
        title: widget.isMorning ? 'Morning' : 'Night',
        time: widget.isMorning ? '07:00 AM' : '09:00 PM',
        durationMinutes: 2,
        isEnabled: true,
        dateKey: _dateKey,
      ),
    );

    if (!mounted) return;
    final formatted = '${(picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod).toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')} ${picked.period == DayPeriod.am ? 'AM' : 'PM'}';
    target.time = formatted;
    try {
      if (target.isInBox) {
        await target.save();
      } else {
        await HivService.scheduleBox.add(target);
      }
      await Notifications.scheduleDailyReminders();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(localization.t('reminder_failed'))),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _isRescheduleLoading = false);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          localization.format('saved_time', {'time': localization.time(formatted)}),
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) Navigator.pop(context, true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              kMainBackgroundBlueNormal,
              kMainBackgroundBlueDark,
              kMainBackgroundBlueDark,
            ],
            radius: 1.2,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: sw * 0.05,
                vertical: sh * 0.02,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(
                          Icons.arrow_back,
                          color: kMainLoadingWhitContainerColor,
                          size: sw * 0.08,
                        ),
                      ),
                      SizedBox(width: sw * 0.04),
                      Text(
                        localization.t('catch_up'),
                        style: TextStyle(
                          color: kMainLoadingWhitContainerColor,
                          fontSize: sw * 0.06,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: sh * 0.04),

                  // Main Message
                  ScaleTransition(
                    scale: Tween<double>(begin: 0.8, end: 1).animate(
                      CurvedAnimation(
                        parent: _animationController,
                        curve: Curves.elasticOut,
                      ),
                    ),
                    child: Container(
                      padding: EdgeInsets.all(sw * 0.06),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            kMainLoadingIndicatorYellowdark
                                .withValues(alpha: 0.2),
                            kMainLoadingIndicatorYellowdark
                                .withValues(alpha: 0.1),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: kMainLoadingIndicatorYellowdark
                              .withValues(alpha: 0.4),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            widget.isMorning ? '☀️' : '🌙',
                            style: TextStyle(fontSize: sw * 0.15),
                          ),
                          SizedBox(height: sw * 0.04),
                          Text(
                            widget.isMorning ? localization.t('missed_morning') : localization.t('missed_night'),
                            style: TextStyle(
                              color: kMainLoadingWhitContainerColor,
                              fontSize: sw * 0.05,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: sw * 0.02),
                          Text(
                            localization.t('no_worries'),
                            style: TextStyle(
                              color: kMainLoadingWhitContainerColor
                                  .withValues(alpha: 0.8),
                              fontSize: sw * 0.04,
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: sh * 0.04),

                  // Why It Matters
                  Container(
                    padding: EdgeInsets.all(sw * 0.05),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.blue.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localization.t('why_brush_now'),
                          style: TextStyle(
                            color: kMainLoadingWhitContainerColor,
                            fontSize: sw * 0.045,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: sw * 0.03),
                        _buildBenefitItem(
                          sw,
                          localization.t('keep_streak'),
                          localization.t('keep_streak_desc'),
                        ),
                        SizedBox(height: sw * 0.02),
                        _buildBenefitItem(
                          sw,
                          localization.t('earn_rewards'),
                          localization.t('earn_rewards_desc'),
                        ),
                        SizedBox(height: sw * 0.02),
                        _buildBenefitItem(
                          sw,
                          localization.t('healthy_teeth'),
                          localization.t('healthy_teeth_desc'),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: sh * 0.04),

                  // Action Buttons
                  if (!_brushCompleted)
                    Column(
                      children: [
                        // I Just Brushed button
                        GestureDetector(
                          onTap:
                              _isBrushLoading || _isRescheduleLoading
                                  ? null
                                  : _markBrushComplete,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              vertical: sh * 0.02,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  _isBrushLoading
                                      ? kMainLoadingIndicatorYellowdark
                                          .withValues(alpha: 0.6)
                                      : kMainLoadingIndicatorYellowdark,
                                  _isBrushLoading
                                      ? kMainLoadingIndicatorYellowdark
                                          .withValues(alpha: 0.4)
                                      : kMainLoadingIndicatorYellowdark
                                          .withValues(alpha: 0.8),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: kMainLoadingIndicatorYellowdark
                                      .withValues(
                                        alpha: _isBrushLoading ? 0.15 : 0.4,
                                      ),
                                  blurRadius: _isBrushLoading ? 6 : 15,
                                  spreadRadius: _isBrushLoading ? 1 : 3,
                                ),
                              ],
                            ),
                            child: Center(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: animation,
                                      child: child,
                                    ),
                                  );
                                },
                                child: _isBrushLoading
                                    ? SizedBox(
                                        key: const ValueKey('loading'),
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            Colors.black.withValues(alpha: 0.7),
                                          ),
                                        ),
                                      )
                                    : Row(
                                        key: const ValueKey('label'),
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.check_circle_outline,
                                            color: Colors.black,
                                            size: sw * 0.05,
                                          ),
                                          SizedBox(width: sw * 0.02),
                                          Text(
                                            localization.t('i_just_brushed'),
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
                        ),

                        SizedBox(height: sh * 0.02),

                        // Reschedule button
                        GestureDetector(
                          onTap:
                              _isBrushLoading || _isRescheduleLoading
                                  ? null
                                  : _reschedule,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              vertical: sh * 0.02,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: _isRescheduleLoading
                                    ? [
                                        Colors.white.withValues(alpha: 0.1),
                                        Colors.white.withValues(alpha: 0.05),
                                      ]
                                    : [
                                        Colors.white.withValues(alpha: 0.2),
                                        Colors.white.withValues(alpha: 0.1),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _isRescheduleLoading
                                    ? Colors.white.withValues(alpha: 0.1)
                                    : Colors.white.withValues(alpha: 0.4),
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: animation,
                                      child: child,
                                    ),
                                  );
                                },
                                child: _isRescheduleLoading
                                    ? SizedBox(
                                        key: const ValueKey('loading'),
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            Colors.white.withValues(alpha: 0.8),
                                          ),
                                        ),
                                      )
                                    : Row(
                                        key: const ValueKey('label'),
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.schedule_outlined,
                                            color: Colors.white,
                                            size: sw * 0.05,
                                          ),
                                          SizedBox(width: sw * 0.02),
                                          Text(
                                            localization.t('reschedule'),
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: sw * 0.045,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: sh * 0.02),

                        // Maybe Later button
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              vertical: sh * 0.02,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Center(
                              child: Text(
                                localization.t('maybe_later'),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontWeight: FontWeight.w500,
                                  fontSize: sw * 0.04,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    // Success state
                    Container(
                      padding: EdgeInsets.all(sw * 0.06),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.green.withValues(alpha: 0.5),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '✨',
                            style: TextStyle(fontSize: sw * 0.15),
                          ),
                          SizedBox(height: sw * 0.03),
                          Text(
                            localization.t('great_job_excl'),
                            style: TextStyle(
                              color: Colors.green,
                              fontSize: sw * 0.06,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: sw * 0.02),
                          Text(
                            localization.t('streak_safe'),
                            style: TextStyle(
                              color: kMainLoadingWhitContainerColor,
                              fontSize: sw * 0.04,
                            ),
                          ),
                        ],
                      ),
                    ),

                  SizedBox(height: sh * 0.03),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBenefitItem(double sw, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '•',
          style: TextStyle(
            color: kMainLoadingIndicatorYellowdark,
            fontSize: sw * 0.05,
          ),
        ),
        SizedBox(width: sw * 0.03),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor,
                  fontSize: sw * 0.04,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor.withValues(alpha: 0.7),
                  fontSize: sw * 0.035,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
