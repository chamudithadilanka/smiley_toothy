import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

class Notifications {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // ── Notification IDs ──
  // Morning: 1001 = 1-hour early,  1002 = 30-min early
  // Night  : 1003 = 1-hour early,  1004 = 30-min early
  static const int morningOneHourId = 1001;
  static const int morningThirtyMinId = 1002;
  static const int nightOneHourId = 1003;
  static const int nightThirtyMinId = 1004;

  // ── Init ──
  static Future<void> init() async {
    tz.initializeTimeZones();
    try {
      final String timeZoneName =
          (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (_) {
      // fallback to Asia/Kolkata if fetching local timezone fails
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    }

    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_notification',
    );

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings);

    // Request Android notification/alarm permissions and create channel
    final androidPlugin =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();

      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'brush_reminder_daily',
        'Daily Brush Reminders',
        description: 'Daily reminders scheduled before brush time',
        importance: Importance.high,
      );
      await androidPlugin.createNotificationChannel(channel);
    }
  }

  // ── Notification Details ──
  static NotificationDetails _notificationDetails({
    Color? color,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'brush_reminder_daily',
        'Daily Brush Reminders',
        channelDescription: 'Daily reminders scheduled before brush time',
        importance: Importance.high,
        priority: Priority.high,
        // Custom monochrome tooth icon shown in status bar
        icon: '@drawable/ic_notification',
        // Accent colour: app blue so the notification looks branded
        color: color ?? const Color(0xFF1565C0),
        colorized: false,
        playSound: true,
        enableVibration: true,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  // ── Parse "07:00 AM" to TimeOfDay ──
  static TimeOfDay? _parseTime(String timeStr) {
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
      return TimeOfDay(hour: h, minute: m);
    } catch (_) {
      return null;
    }
  }

  // ── Schedule a single zoned notification for a specific date/time ──
  static Future<void> _scheduleZoned({
    required int id,
    required String title,
    required String body,
    required DateTime targetDateTime,
  }) async {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    final tz.TZDateTime scheduledDate = tz.TZDateTime.from(
      targetDateTime,
      tz.local,
    );

    // If the time is in the past, do not schedule
    if (scheduledDate.isBefore(now)) {
      return;
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      _notificationDetails(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // ── Schedule BOTH reminders (1h + 30min) for a single session on a specific date ──
  static Future<void> _scheduleSessionRemindersForDate({
    required int oneHourId,
    required int thirtyMinId,
    required String sessionLabel,
    required String brushTime,
    required String emoji,
    required DateTime targetDate,
  }) async {
    final parsed = _parseTime(brushTime);
    if (parsed == null) return;

    final scheduledTime = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      parsed.hour,
      parsed.minute,
    );

    final oneHourBefore = scheduledTime.subtract(const Duration(hours: 1));
    final thirtyMinBefore = scheduledTime.subtract(const Duration(minutes: 30));

    // 1-hour reminder
    await _scheduleZoned(
      id: oneHourId,
      title: '$emoji $sessionLabel Brush Reminder – 1 Hour',
      body: 'Brush time in 1 hour! ($brushTime) 🦷 Get ready soon!',
      targetDateTime: oneHourBefore,
    );

    // 30-minute reminder
    await _scheduleZoned(
      id: thirtyMinId,
      title: '$emoji $sessionLabel Brush Reminder – 30 Min',
      body: 'Brush time in 30 minutes! ($brushTime) 🦷 Almost time!',
      targetDateTime: thirtyMinBefore,
    );
  }

  // ── Show an immediate notification ──
  static Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
    String? notificationId,
  }) async {
    await _plugin.show(id, title, body, _notificationDetails());
    await saveNotification(title, body, notificationId: notificationId);
  }

  // ── Schedule a missed reminder for a single session on a specific date ──
  static Future<void> _scheduleMissedReminderForDate({
    required int id,
    required String sessionLabel,
    required String brushTime,
    required String emoji,
    required DateTime targetDate,
  }) async {
    final parsed = _parseTime(brushTime);
    if (parsed == null) return;

    final scheduledTime = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      parsed.hour,
      parsed.minute,
    );

    // Fired 10 minutes after scheduled brush time
    final missedTime = scheduledTime.add(const Duration(minutes: 10));

    await _scheduleZoned(
      id: id,
      title: '⏰ Missed $sessionLabel Brushing!',
      body:
          'You missed your $sessionLabel brushing session ($brushTime). Don\'t forget to brush your teeth! 🦷',
      targetDateTime: missedTime,
    );
  }

  // ── Main scheduling: Morning + Night, each gets 2 reminders + 1 missed reminder, scheduled for the next 7 days ──
  static Future<void> scheduleDailyReminders() async {
    await syncPastNotifications();

    final now = DateTime.now();

    for (int d = 0; d < 7; d++) {
      final targetDate = now.add(Duration(days: d));
      final dateKey =
          '${targetDate.year}-${targetDate.month.toString().padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}';

      final schedules = HivService.getSchedulesForDate(dateKey);

      final morningSchedule = schedules.firstWhere(
        (s) => s.title == 'Morning',
        orElse:
            () => ScheduleModel(
              title: 'Morning',
              time: '07:00 AM',
              durationMinutes: 2,
              isEnabled: true,
              dateKey: dateKey,
            ),
      );

      final nightSchedule = schedules.firstWhere(
        (s) => s.title == 'Night',
        orElse:
            () => ScheduleModel(
              title: 'Night',
              time: '09:00 PM',
              durationMinutes: 2,
              isEnabled: true,
              dateKey: dateKey,
            ),
      );

      final morningOneHourId = 1000 + d * 10 + 1;
      final morningThirtyMinId = 1000 + d * 10 + 2;
      final nightOneHourId = 1000 + d * 10 + 3;
      final nightThirtyMinId = 1000 + d * 10 + 4;
      final morningMissedId = 1000 + d * 10 + 5;
      final nightMissedId = 1000 + d * 10 + 6;

      // ── Morning (2 reminders + 1 missed reminder) ──
      if (morningSchedule.isEnabled && !morningSchedule.isCompleted) {
        await _scheduleSessionRemindersForDate(
          oneHourId: morningOneHourId,
          thirtyMinId: morningThirtyMinId,
          sessionLabel: 'Morning',
          brushTime: morningSchedule.time,
          emoji: '☀️',
          targetDate: targetDate,
        );

        await _scheduleMissedReminderForDate(
          id: morningMissedId,
          sessionLabel: 'Morning',
          brushTime: morningSchedule.time,
          emoji: '☀️',
          targetDate: targetDate,
        );
      } else {
        await _plugin.cancel(morningOneHourId);
        await _plugin.cancel(morningThirtyMinId);
        await _plugin.cancel(morningMissedId);
      }

      // ── Night (2 reminders + 1 missed reminder) ──
      if (nightSchedule.isEnabled && !nightSchedule.isCompleted) {
        await _scheduleSessionRemindersForDate(
          oneHourId: nightOneHourId,
          thirtyMinId: nightThirtyMinId,
          sessionLabel: 'Night',
          brushTime: nightSchedule.time,
          emoji: '🌙',
          targetDate: targetDate,
        );

        await _scheduleMissedReminderForDate(
          id: nightMissedId,
          sessionLabel: 'Night',
          brushTime: nightSchedule.time,
          emoji: '🌙',
          targetDate: targetDate,
        );
      } else {
        await _plugin.cancel(nightOneHourId);
        await _plugin.cancel(nightThirtyMinId);
        await _plugin.cancel(nightMissedId);
      }
    }
  }

  // ── Cancel one session's reminders for all 7 days ──
  static Future<void> cancelReminder({required bool isMorning}) async {
    for (int d = 0; d < 7; d++) {
      if (isMorning) {
        await _plugin.cancel(1000 + d * 10 + 1);
        await _plugin.cancel(1000 + d * 10 + 2);
        await _plugin.cancel(1000 + d * 10 + 5);
      } else {
        await _plugin.cancel(1000 + d * 10 + 3);
        await _plugin.cancel(1000 + d * 10 + 4);
        await _plugin.cancel(1000 + d * 10 + 6);
      }
    }
  }

  // ── Cancel all reminders ──
  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  // ── Immediate test notification (fires right now) ──
  static Future<void> showTestNotification() async {
    await _plugin.show(
      9999,
      '🦷 Smiley Toothy – Test',
      'Notifications are working! ✅',
      _notificationDetails(),
    );
  }

  static Future<void> saveNotification(
    String title,
    String body, {
    String? notificationId,
    DateTime? date,
  }) async {
    print("Saving notification: $title");

    HivService.saveNotification(
      title: title,
      body: body,
      id: notificationId,
      date: date,
    );
  }

  // ── Sync past scheduled notifications to the history box ──
  static Future<void> syncPastNotifications() async {
    try {
      final appStart = HivService.getOrSetAppStartDate();
      final appStartDateOnly = DateTime(appStart.year, appStart.month, appStart.day);
      final now = DateTime.now();

      final lastClear = HivService.getLastClearAllTime();
      final deletedIds = HivService.getDeletedNotificationIds();

      // Check schedules for the last 7 days up to today
      for (int d = -7; d <= 0; d++) {
        final targetDate = now.add(Duration(days: d));
        final dateKey =
            '${targetDate.year}-${targetDate.month.toString().padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}';

        final targetDateOnly = DateTime(targetDate.year, targetDate.month, targetDate.day);
        if (targetDateOnly.isBefore(appStartDateOnly)) {
          continue;
        }

        final schedules = HivService.getSchedulesForDate(dateKey);

        for (final schedule in schedules) {
          if (!schedule.isEnabled) continue;

          final parsed = _parseTime(schedule.time);
          if (parsed == null) continue;

          final scheduledTime = DateTime(
            targetDate.year,
            targetDate.month,
            targetDate.day,
            parsed.hour,
            parsed.minute,
          );

          final oneHourBefore = scheduledTime.subtract(const Duration(hours: 1));
          final thirtyMinBefore = scheduledTime.subtract(const Duration(minutes: 30));
          final missedTime = scheduledTime.add(const Duration(minutes: 10));

          final isMorning = schedule.title == 'Morning';
          final emoji = isMorning ? '☀️' : '🌙';

          bool shouldSync(DateTime targetTime, String id) {
            if (lastClear != null && targetTime.isBefore(lastClear)) {
              return false;
            }
            if (deletedIds.contains(id)) {
              return false;
            }
            return true;
          }

          // 1. 1-Hour Reminder
          if (oneHourBefore.isBefore(now)) {
            final id = 'reminder_${schedule.title.toLowerCase()}_1h_$dateKey';
            if (shouldSync(oneHourBefore, id)) {
              HivService.saveNotification(
                id: id,
                title: '$emoji ${schedule.title} Brush Reminder – 1 Hour',
                body: 'Brush time in 1 hour! (${schedule.time}) 🦷 Get ready soon!',
                date: oneHourBefore,
              );
            }
          }

          // 2. 30-Min Reminder
          if (thirtyMinBefore.isBefore(now)) {
            final id = 'reminder_${schedule.title.toLowerCase()}_30m_$dateKey';
            if (shouldSync(thirtyMinBefore, id)) {
              HivService.saveNotification(
                id: id,
                title: '$emoji ${schedule.title} Brush Reminder – 30 Min',
                body: 'Brush time in 30 minutes! (${schedule.time}) 🦷 Almost time!',
                date: thirtyMinBefore,
              );
            }
          }

          // 3. Completion or Missed
          if (schedule.isCompleted) {
            final id = 'completed_${schedule.title.toLowerCase()}_$dateKey';
            if (shouldSync(scheduledTime, id)) {
              HivService.saveNotification(
                id: id,
                title: '🎉 ${schedule.title} Brushing Completed!',
                body: 'Great job keeping your teeth clean! 🦷',
                date: scheduledTime,
              );
            }
          } else if (missedTime.isBefore(now)) {
            final id = 'missed_${schedule.title.toLowerCase()}_$dateKey';
            if (shouldSync(missedTime, id)) {
              HivService.saveNotification(
                id: id,
                title: '⏰ Missed ${schedule.title} Brushing!',
                body:
                    'You missed your ${schedule.title} brushing session (${schedule.time}). Don\'t forget to brush your teeth! 🦷',
                date: missedTime,
              );
            }
          }
        }
      }
    } catch (e) {
      print("Error in syncPastNotifications: $e");
    }
  }

  // ── Clear delivered notifications from the system tray/status bar without canceling future ones ──
  static Future<void> clearDeliveredNotifications() async {
    try {
      // Cancel completed notifications
      await _plugin.cancel(9001);
      await _plugin.cancel(9002);

      // Cancel today's active reminder/missed notifications
      await _plugin.cancel(1001);
      await _plugin.cancel(1002);
      await _plugin.cancel(1003);
      await _plugin.cancel(1004);
      await _plugin.cancel(1005);
      await _plugin.cancel(1006);

      print("Cleared delivered notifications from system tray");
    } catch (e) {
      print("Error clearing delivered notifications: $e");
    }
  }

  // ── Cancel a specific delivered notification from the system tray based on its history item ──
  static Future<void> cancelSpecificDeliveredNotification(
      Map<String, dynamic> item) async {
    try {
      final title = item['title']?.toString() ?? '';
      final isMorning = title.contains('Morning');

      if (title.contains('Completed')) {
        await _plugin.cancel(isMorning ? 9001 : 9002);
      } else if (title.contains('Reminder')) {
        if (isMorning) {
          await _plugin.cancel(1001);
          await _plugin.cancel(1002);
        } else {
          await _plugin.cancel(1003);
          await _plugin.cancel(1004);
        }
      } else if (title.contains('Missed')) {
        await _plugin.cancel(isMorning ? 1005 : 1006);
      }
    } catch (e) {
      print("Error canceling specific delivered notification: $e");
    }
  }
}
