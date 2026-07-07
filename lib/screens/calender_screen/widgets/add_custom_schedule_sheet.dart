import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';

class AddCustomScheduleSheet extends StatefulWidget {
  final String dateKey;
  final VoidCallback onScheduleAdded;

  const AddCustomScheduleSheet({
    super.key,
    required this.dateKey,
    required this.onScheduleAdded,
  });

  @override
  State<AddCustomScheduleSheet> createState() => _AddCustomScheduleSheetState();
}

class _AddCustomScheduleSheetState extends State<AddCustomScheduleSheet> {
  late TimeOfDay _selectedTime;
  late int _durationMinutes;
  late String _customTitle;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedTime = TimeOfDay.now();
    _durationMinutes = 2;
    _customTitle = '';
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final hourStr = hour.toString().padLeft(2, '0');
    return '$hourStr:$minute $period';
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: kMainLoadingIndicatorYellowdark,
            onSurface: Colors.black,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _addSchedule() async {
    if (_customTitle.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter a schedule name'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final timeStr = _formatTimeOfDay(_selectedTime);
      final schedule = ScheduleModel(
        title: _customTitle.trim(),
        time: timeStr,
        durationMinutes: _durationMinutes,
        isEnabled: true,
        dateKey: widget.dateKey,
        isCompleted: false,
      );

      HivService.saveSchedule(schedule);
      await Notifications.scheduleDailyReminders();
      AppUtils.playSound('assets/sounds/success.mp3');

      if (mounted) {
        widget.onScheduleAdded();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ "$_customTitle" scheduled for ${_formatTimeOfDay(_selectedTime)}'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: [
            kMainBackgroundBlueNormal,
            kMainBackgroundBlueDark,
            kMainBackgroundBlueDark,
          ],
          radius: 1.2,
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            sw * 0.05,
            sh * 0.02,
            sw * 0.05,
            sh * 0.04 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add Custom Schedule',
                    style: TextStyle(
                      color: kMainLoadingWhitContainerColor,
                      fontSize: sw * 0.06,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(
                      Icons.close,
                      color: kMainLoadingWhitContainerColor,
                      size: sw * 0.06,
                    ),
                  ),
                ],
              ),

              SizedBox(height: sh * 0.03),

              // ── Schedule Name Input ──
              Text(
                'Schedule Name',
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor,
                  fontSize: sw * 0.04,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: sh * 0.01),
              TextField(
                onChanged: (value) => setState(() => _customTitle = value),
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor,
                  fontSize: sw * 0.04,
                ),
                decoration: InputDecoration(
                  hintText: 'e.g., Afternoon Brush, Floss Time',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: sw * 0.04,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: kMainLoadingIndicatorYellowdark,
                      width: 2,
                    ),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: sw * 0.04,
                    vertical: sh * 0.015,
                  ),
                ),
              ),

              SizedBox(height: sh * 0.03),

              // ── Time Picker ──
              Text(
                'Brush Time',
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor,
                  fontSize: sw * 0.04,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: sh * 0.01),
              GestureDetector(
                onTap: _pickTime,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: sw * 0.04,
                    vertical: sh * 0.015,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: kMainLoadingIndicatorYellowdark,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatTimeOfDay(_selectedTime),
                        style: TextStyle(
                          color: kMainLoadingIndicatorYellowdark,
                          fontSize: sw * 0.05,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Icon(
                        Icons.access_time,
                        color: kMainLoadingIndicatorYellowdark,
                        size: sw * 0.06,
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: sh * 0.03),

              // ── Duration Selector ──
              Text(
                'Duration (minutes)',
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor,
                  fontSize: sw * 0.04,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: sh * 0.01),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: sw * 0.04,
                  vertical: sh * 0.01,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (_durationMinutes > 1) {
                          setState(() => _durationMinutes--);
                        }
                      },
                      child: Container(
                        width: sw * 0.12,
                        height: sh * 0.05,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.remove,
                          color: kMainLoadingIndicatorYellowdark,
                          size: sw * 0.05,
                        ),
                      ),
                    ),
                    Text(
                      '$_durationMinutes',
                      style: TextStyle(
                        color: kMainLoadingWhitContainerColor,
                        fontSize: sw * 0.06,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (_durationMinutes < 30) {
                          setState(() => _durationMinutes++);
                        }
                      },
                      child: Container(
                        width: sw * 0.12,
                        height: sh * 0.05,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.add,
                          color: kMainLoadingIndicatorYellowdark,
                          size: sw * 0.05,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: sh * 0.04),

              // ── Info Box ──
              Container(
                padding: EdgeInsets.all(sw * 0.04),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.15),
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
                      '💡 Reminders',
                      style: TextStyle(
                        color: kMainLoadingWhitContainerColor,
                        fontSize: sw * 0.04,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: sh * 0.01),
                    Text(
                      '• 1 hour before: ${_formatTimeOfDay(TimeOfDay(hour: (_selectedTime.hour - 1) % 24, minute: _selectedTime.minute))}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: sw * 0.035,
                      ),
                    ),
                    SizedBox(height: sh * 0.005),
                    Text(
                      '• 30 min before: ${_formatTimeOfDay(TimeOfDay(hour: _selectedTime.hour, minute: (_selectedTime.minute - 30 + 60) % 60))}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: sw * 0.035,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: sh * 0.04),

              // ── Action Buttons ──
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: sh * 0.015),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: sw * 0.04,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: sw * 0.03),
                  Expanded(
                    child: GestureDetector(
                      onTap: _isLoading ? null : _addSchedule,
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: sh * 0.015),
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
                              color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.4),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Center(
                          child: _isLoading
                              ? SizedBox(
                                  width: sw * 0.05,
                                  height: sw * 0.05,
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.black.withValues(alpha: 0.7),
                                    ),
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  'Add Schedule',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: sw * 0.04,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: sh * 0.02),
            ],
          ),
        ),
      ),
    );
  }
}
