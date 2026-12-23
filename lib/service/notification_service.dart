import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../models/schedule_model.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  // ── Init ──
  static Future<void> init() async {
    tz.initializeTimeZones();

    const androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS:     iosSettings,
    );

    await _plugin.initialize(settings);

    // ── Android permissions ── (fixed)
// ✅ CORRECT — keep < > on same line as the method call
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.requestExactAlarmsPermission();
      // await androidPlugin.requestPermission();
    }
  }

  // ── Notification details ──
  static NotificationDetails _notificationDetails() {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'brush_reminder',
        localization.t('legacy_reminders'),
        channelDescription: localization.t('legacy_desc'),
        importance: Importance.high,
        priority:   Priority.high,
        icon:       '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  // ── Parse "07:00 AM" → DateTime ──
  static DateTime? _parseScheduleTime(String timeStr) {
    try {
      final raw      = timeStr.trim();
      final spIdx    = raw.lastIndexOf(' ');
      final timePart = spIdx != -1 ? raw.substring(0, spIdx).trim() : raw;
      final period   = spIdx != -1
          ? raw.substring(spIdx + 1).trim().toUpperCase()
          : '';
      final colIdx = timePart.indexOf(':');
      int h = int.parse(
          colIdx != -1 ? timePart.substring(0, colIdx) : timePart);
      int m = int.parse(
          colIdx != -1 ? timePart.substring(colIdx + 1) : '0');
      if (period == 'PM' && h != 12) h += 12;
      if (period == 'AM' && h == 12) h = 0;
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, h, m);
    } catch (_) {
      return null;
    }
  }

  // ── Schedule 30-min reminder ──
  static Future<void> scheduleReminder(ScheduleModel schedule) async {
    final scheduledTime = _parseScheduleTime(schedule.time);
    if (scheduledTime == null) return;

    final reminderTime = scheduledTime.subtract(const Duration(minutes: 30));
    final now          = DateTime.now();

    // Skip if already passed
    if (reminderTime.isBefore(now)) return;

    final isMorning = schedule.title == 'Morning';
    final notifId   = isMorning ? 1001 : 1002;

    await _plugin.zonedSchedule(
      notifId,
      isMorning
          ? localization.t('legacy_morning')
          : localization.t('legacy_night'),
      localization.format('legacy_alert', {'time': localization.time(schedule.time)}),
      tz.TZDateTime.from(reminderTime, tz.local),
      _notificationDetails(),

      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,

      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // ── Schedule all today's reminders ──
  static Future<void> scheduleAllReminders(
      List<ScheduleModel> schedules) async {
    for (final s in schedules) {
      if (s.isEnabled && !s.isCompleted) {
        await scheduleReminder(s);
      }
    }
  }

  // ── Cancel one ──
  static Future<void> cancelReminder(bool isMorning) async {
    await _plugin.cancel(isMorning ? 1001 : 1002);
  }

  // ── Cancel all ──
  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  // ── Test notification ──
  static Future<void> showTestNotification() async {
    await _plugin.show(
      9999,
      localization.t('test_alert'),
      localization.t('alerts_work'),
      _notificationDetails(),
    );
  }
}
