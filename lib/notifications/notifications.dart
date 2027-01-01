import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/utils/app_utils.dart';
import '../l10n/localization_service.dart';
import '../models/schedule_model.dart';
import '../service/hive_service.dart';
import 'reminder_action.dart';

class BrushReminder {
  const BrushReminder(this.action, this.at, this.time, {this.customTitle});
  final ReminderAction action;
  final DateTime at;
  final String time;
  final String? customTitle;
  static const customBase = 1200000000;
  static const leads = [60, 30, 0];

  // Unlike a rolling index, this remains the same after a midnight refresh.
  int get id =>
      action.customKey != null
          ? customBase + action.customKey! * 3
          : 20000 +
              DateTime.utc(
                    at.year,
                    at.month,
                    at.day,
                  ).difference(DateTime.utc(2020)).inDays *
                  2 +
              (action.session == 'Night' ? 1 : 0);

  String get routineTitle =>
      customTitle ??
      localization.t(
        action.session == 'Morning' ? 'morning_routine' : 'night_routine',
      );
  String get title =>
      customTitle ??
      "${action.session == 'Morning' ? '☀️' : '🌙'} $routineTitle";
  static String caption(int lead) =>
      localization.t(lead == 0 ? 'brush_alert' : 'brush_in_$lead');
  String get body => message(0);
  String message(int lead) => "${caption(lead)}  ·  ${localization.time(time)}";

  // The plugin uses a distinct request per delivery. The native Android
  // receiver uses one visible card and separate PendingIntents instead.
  int requestId(int lead) =>
      id +
      (action.customKey == null ? 20000 : 1) *
          (lead == 0
              ? 0
              : lead == 30
              ? 1
              : 2);
  Iterable<({int id, DateTime at, String body})> alertsAfter(
    DateTime now,
  ) sync* {
    for (final lead in leads) {
      final when = at.subtract(Duration(minutes: lead));
      if (when.isAfter(now)) {
        yield (id: requestId(lead), at: when, body: message(lead));
      }
    }
  }

  static const grace = Duration(minutes: 10);
  bool missedAt(DateTime now) => !now.isBefore(at.add(grace));

  static BrushReminder? missedToday(DateTime now) {
    final reminder = dueToday(now);
    return reminder != null && reminder.missedAt(now) ? reminder : null;
  }

  /// Once a newer routine is due, do not prompt for the older one.
  static BrushReminder? dueToday(DateTime now) {
    BrushReminder? latest;
    bool completed = false;
    for (final slot in HivService.peekSchedulesForDate(AppUtils.dateKey(now))) {
      final reminder = from(slot);
      if (reminder == null || reminder.at.isAfter(now)) continue;
      if (latest == null || reminder.at.isAfter(latest.at)) {
        latest = reminder;
        completed = slot.isCompleted;
      }
    }
    if (latest == null || completed) return null;
    final cleared = HivService.getLastClearAllTime();
    if (HivService.popupSeen(latest.action.session!, latest.at) ||
        (cleared != null && !latest.at.isAfter(cleared)) ||
        HivService.getDeletedNotificationIds().contains(
          latest.action.historyId,
        )) {
      return null;
    }
    return latest;
  }

  static BrushReminder? from(
    ScheduleModel schedule, {
    bool includeCustom = false,
  }) {
    if (!schedule.isEnabled) return null;
    final custom = schedule.title != 'Morning' && schedule.title != 'Night';
    if (custom && (!includeCustom || schedule.key is! int)) return null;
    final session = custom ? 'custom-${schedule.key}' : schedule.title;
    final action = ReminderAction.parse('brush:${schedule.dateKey}:$session');
    if (action == null) return null;
    final date = DateTime.parse(schedule.dateKey);
    final match = RegExp(
      r'^(\d{1,2}):(\d\d)\s*(AM|PM)?$',
    ).firstMatch(schedule.time.trim().toUpperCase());
    if (match == null) return null;
    var hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    if (hour > 23 || minute > 59) return null;
    if (match[3] != null) {
      if (hour < 1 || hour > 12) return null;
      hour = hour % 12 + (match[3] == 'PM' ? 12 : 0);
    }
    return BrushReminder(
      action,
      DateTime(date.year, date.month, date.day, hour, minute),
      schedule.time,
      customTitle: custom ? schedule.title : null,
    );
  }
}

enum ReminderAccess { disabled, flexible, enabled }

class Notifications {
  static const _alarms = MethodChannel('smiley/brush_alarms');
  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

  static Future<ReminderAccess?> access() async {
    try {
      final android = _android;
      if (android == null) return null;
      if (await android.areNotificationsEnabled() != true) {
        return ReminderAccess.disabled;
      }
      final channels = await android.getNotificationChannels();
      if (channels?.any(
            (c) => c.id == _channel && c.importance == Importance.none,
          ) ==
          true) {
        return ReminderAccess.disabled;
      }
      return await android.canScheduleExactNotifications() == true
          ? ReminderAccess.enabled
          : ReminderAccess.flexible;
    } catch (e) {
      return null;
    }
  }

  static Future<void> openSettings(ReminderAccess access) =>
      _alarms.invokeMethod<void>(
        'settings',
        access == ReminderAccess.flexible ? 'exact' : 'notifications',
      );

  static final _plugin = FlutterLocalNotificationsPlugin();
  // Referenced by name, so it must also be listed in res/raw/keep.xml.
  static const _icon = 'ic_tooth_status';
  static const _channel = 'brush_reminder_daily';
  static String get _name => localization.t('brush_channel');
  static String get _description => localization.t('brush_channel_desc');

  // Registration and the first frame may both request setup. Share the same
  // platform initialization and let a later launch retry a failed attempt.
  static Future<void>? _setup;

  static Future<void> startForProfile() async {
    try {
      await (_setup ??= init());
    } catch (_) {
      _setup = null;
      rethrow;
    }
    if (HivService.isRegistered()) await scheduleDailyReminders();
  }

  static Future<void> init() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      _alarms.setMethodCallHandler((call) async {
        if (call.method == 'tap') await _takeTap();
      });
      await _takeTap();
    }
    tz.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Colombo'));
    }

    await _initializeActions(requestPermissions: true);

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true &&
        launch?.notificationResponse != null) {
      ReminderAction.receive(launch!.notificationResponse!);
    }

    final android =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    if (android != null) {
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          _channel,
          _name,
          description: _description,
          importance: Importance.high,
        ),
      );
      // Never hold alarm registration behind a permission dialog.
      if (!HivService.getBool('requested_notifications')) {
        unawaited(_requestAccess(android));
      }
    }
  }

  static Future<void> _takeTap() async {
    final tap = await _alarms.invokeMapMethod<String, String>('takeTap');
    if (tap == null) return;
    final action = ReminderAction.parse(
      tap['payload'],
      edit: tap['action'] == ReminderAction.reschedule,
    );
    if (action?.session != null) ReminderAction.pending.value = action;
  }

  static Future<void> _requestAccess(
    AndroidFlutterLocalNotificationsPlugin android,
  ) async {
    try {
      await android.requestNotificationsPermission();
      HivService.setBool('requested_notifications', true);
    } catch (error) {
      debugPrint('Notification permission unavailable: $error');
    }
  }

  static Future<void> _initializeActions({
    bool requestPermissions = false,
  }) async {
    final ios = DarwinInitializationSettings(
      requestAlertPermission: requestPermissions,
      requestSoundPermission: requestPermissions,
      requestBadgePermission: requestPermissions,
      notificationCategories: [
        DarwinNotificationCategory(
          ReminderAction.category,
          actions: [
            for (final key in [ReminderAction.reschedule, ReminderAction.view])
              DarwinNotificationAction.plain(
                key,
                localization.t(key),
                options: const {DarwinNotificationActionOption.foreground},
              ),
          ],
        ),
      ],
    );
    await _plugin.initialize(
      InitializationSettings(
        android: const AndroidInitializationSettings(_icon),
        iOS: ios,
      ),
      onDidReceiveNotificationResponse: ReminderAction.receive,
    );
  }

  static Future<void> refreshLanguage() async {
    if (_setup == null) return;
    await _setup;
    if (_plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >() !=
        null) {
      await _initializeActions();
    }
    final android =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        _channel,
        _name,
        description: _description,
        importance: Importance.high,
      ),
    );
    await scheduleDailyReminders();
  }

  static NotificationDetails reminderDetails(
    String body, {
    bool dentist = false,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        dentist ? 'dentist_visits' : _channel,
        dentist ? localization.t('dentist_channel') : _name,
        channelDescription: dentist ? null : _description,
        icon: _icon,
        color: const Color(0xFF1268F3),
        onlyAlertOnce: true,
        category: AndroidNotificationCategory.reminder,
        styleInformation: BigTextStyleInformation(body),
        importance: Importance.high,
        priority: Priority.high,
        actions: [
          for (final key in [ReminderAction.reschedule, ReminderAction.view])
            AndroidNotificationAction(
              key,
              localization.t(key),
              showsUserInterface: true,
              cancelNotification: true,
            ),
        ],
      ),
      iOS: const DarwinNotificationDetails(
        categoryIdentifier: ReminderAction.category,
        presentAlert: true,
        presentSound: true,
        presentBadge: true,
      ),
    );
  }

  static Future<void> cancelSpecificDeliveredNotification(
    Map<String, dynamic> item,
  ) async {
    if (_setup == null) return;
    try {
      await _setup;
      final rawId = item['id'];
      if (rawId == null) return;

      final notificationId =
          rawId is int ? rawId : int.tryParse(rawId.toString());
      if (notificationId == null) return;

      await _plugin.cancel(notificationId);
    } catch (error) {
      debugPrint('Error cancelling notification: $error');
    }
  }

  static Future<void> cancelAppointment(int id) => _plugin.cancel(id);
  static Future<bool> scheduleAppointment({
    required int id,
    required String visitId,
    required DateTime when,
    required String title,
    required String body,
  }) async {
    if (!when.isAfter(DateTime.now())) return false;
    final android =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    final ios =
        _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
    var mode = AndroidScheduleMode.exactAllowWhileIdle;
    if (android != null) {
      if (await android.areNotificationsEnabled() != true) return false;
      if (await android.canScheduleExactNotifications() != true) {
        mode = AndroidScheduleMode.inexactAllowWhileIdle;
      }
    } else if (ios != null) {
      if ((await ios.checkPermissions())?.isEnabled != true) return false;
    } else {
      return false;
    }
    await _schedule(id, when, title, body, ReminderAction.visit(visitId), mode);
    return true;
  }

  static Future<void> _schedule(
    int id,
    DateTime when,
    String title,
    String body,
    ReminderAction action,
    AndroidScheduleMode mode,
  ) {
    return _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(when, tz.local),
      reminderDetails(body, dentist: action.visitId != null),
      payload: action.payload,
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static List<BrushReminder> upcoming(
    Iterable<ScheduleModel> slots,
    DateTime now,
  ) {
    final result = <int, BrushReminder>{};
    for (final slot in slots) {
      if (slot.isCompleted) continue;
      final reminder = BrushReminder.from(slot, includeCustom: true);
      if (reminder != null && reminder.at.isAfter(now)) {
        result[reminder.id] = reminder;
      }
    }
    return result.values.toList();
  }

  // Serialize refreshes. A second save must win even if the first alarm
  // update is still waiting on the platform channel.
  static Future<void> _queue = Future.value();
  static Future<void> scheduleDailyReminders() {
    final update = _queue.then((_) => _refresh());
    _queue = update.catchError(
      (Object e) => debugPrint('Reminder update failed: $e'),
    );
    return update;
  }

  // Persist local wall times, including exceptions beyond the first week.
  // Defaults follow the same latest-times rule as getSchedulesForDate.
  static Map<String, dynamic> androidPlan(
    Iterable<ScheduleModel> slots,
    DateTime now,
  ) {
    final days = <String, Map<String, Object>>{};
    final latest = <String, BrushReminder>{};
    final customDays = <String, String>{};
    final today = AppUtils.dateKey(now);
    Map<String, Object> content(BrushReminder r) => {
      'minute': r.at.hour * 60 + r.at.minute,
      'title': r.routineTitle,
      'time': localization.time(r.time),
      'body': r.body,
      for (final lead in BrushReminder.leads)
        if (lead != 0) 'before$lead': r.message(lead),
      if (r.action.customKey != null) 'id': r.id,
    };
    for (final slot in slots) {
      if (slot.dateKey.compareTo(today) < 0) continue;
      final day = days.putIfAbsent(slot.dateKey, () => {});
      final reminder = BrushReminder.from(slot, includeCustom: true);
      if (reminder == null) continue;
      if (reminder.action.customKey != null) {
        if (!slot.isCompleted && reminder.at.isAfter(now)) {
          final key = reminder.action.session!;
          customDays[key] = slot.dateKey;
          day[key] = content(reminder);
        }
        continue;
      }
      final previous = latest[slot.title];
      if (previous == null || reminder.at.isAfter(previous.at)) {
        latest[slot.title] = reminder;
      }
      if (!slot.isCompleted) day[slot.title] = content(reminder);
    }
    return {
      'days': days,
      'customDays': customDays,
      'defaults': latest.map(
        (key, reminder) => MapEntry(key, content(reminder)),
      ),
      'channel': _channel,
      'dismiss': localization.t('dismiss'),
      'captions': {
        for (final lead in BrushReminder.leads)
          '$lead': {
            'full': BrushReminder.caption(lead).replaceAll(' 🦷', ''),
            'compact': localization.t('brush_short_$lead'),
            'bubble': localization.t('bubble_$lead'),
          },
      },
      for (final key in [ReminderAction.reschedule, ReminderAction.view])
        key: localization.t(key),
    };
  }

  static Future<void> stopBrushing() async {
    await _queue;
    try {
      // A native alarm plan can outlive a failed Flutter plugin startup.
      if (defaultTargetPlatform == TargetPlatform.android) {
        try {
          await _alarms.invokeMethod<void>('replace');
        } on MissingPluginException {
          // No Android alarm host on this platform.
        }
      }
      if (_setup == null) return;
      await _setup;
      for (final request in await _plugin.pendingNotificationRequests()) {
        if (_isBrushId(request.id)) await _plugin.cancel(request.id);
      }
      await clearDeliveredNotifications();
    } catch (error) {
      debugPrint('Could not stop reminders: $error');
    }
  }

  static Future<void> _refresh() async {
    // Native schedule edits can also run independently of profile startup.
    if (_setup != null) {
      await _setup;
      if (!HivService.isRegistered()) return;
    }
    final now = DateTime.now();
    final slots = <ScheduleModel>[];
    for (var i = 0; i < 7; i++) {
      final date = DateTime(now.year, now.month, now.day + i);
      slots.addAll(HivService.getSchedulesForDate(AppUtils.dateKey(date)));
    }
    final reminders = upcoming(slots, now);
    await HivService.restoreReminders({
      for (final reminder in reminders)
        if (reminder.action.customKey == null) reminder.action.historyId,
    });
    if (_android != null) {
      await _alarms.invokeMethod<void>(
        'replace',
        jsonEncode(androidPlan(HivService.schedules, now)),
      );
      // Remove only old plugin-scheduled brush alarms on upgrade.
      if (!HivService.getBool('native_brush_alarms')) {
        for (final request in await _plugin.pendingNotificationRequests()) {
          if ((request.id >= 1001 && request.id <= 1066) ||
              _isBrushId(request.id)) {
            await _plugin.cancel(request.id);
          }
        }
        HivService.setBool('native_brush_alarms', true);
      }
      await syncPastNotifications();
      return;
    }
    await syncPastNotifications();
    final alerts = [
      for (final reminder in reminders)
        for (final alert in reminder.alertsAfter(now)) (reminder, alert),
    ]..sort((a, b) => a.$2.at.compareTo(b.$2.at));
    // Leave room in the iOS pending notification queue for other alerts.
    final planned = alerts.take(60);
    final ids = planned.map((e) => e.$2.id).toSet();
    for (final request in await _plugin.pendingNotificationRequests()) {
      final legacy = request.id >= 1001 && request.id <= 1066;
      if (legacy || (_isBrushId(request.id) && !ids.contains(request.id))) {
        await _plugin.cancel(request.id);
      }
    }
    const mode = AndroidScheduleMode.exactAllowWhileIdle;
    for (final (reminder, alert) in planned) {
      if (!alert.at.isAfter(DateTime.now())) continue;
      await _schedule(
        alert.id,
        alert.at,
        reminder.title,
        alert.body,
        reminder.action,
        mode,
      );
    }
  }

  static bool _isBrushId(int id) =>
      (id >= 20000 && id < 100000) || id >= BrushReminder.customBase;

  static Future<void> finishRoutine(ScheduleModel slot) async {
    final reminder = BrushReminder.from(slot, includeCustom: true);
    if (reminder == null) return;
    if (_setup != null) {
      try {
        await _setup;
        if (_android != null) await scheduleDailyReminders();
        for (final lead in BrushReminder.leads) {
          await _plugin.cancel(reminder.requestId(lead));
        }
      } catch (error) {
        debugPrint('Could not dismiss reminder: $error');
      }
    }
    try {
      await syncPastNotifications();
    } catch (error) {
      debugPrint('Could not refresh the inbox: $error');
    }
  }

  static Future<void> syncPastNotifications() async {
    final now = DateTime.now();
    final first = DateUtils.dateOnly(HivService.getOrSetAppStartDate());
    final cleared = HivService.getLastClearAllTime();
    final deleted =
        HivService.getDeletedNotificationIds()
            .map((id) => ReminderAction.fromHistory(id)?.historyId ?? id)
            .toSet();
    final history = HivService.getNotifications();
    final items = <String, Map<String, dynamic>>{};
    // Convert older 1 hour, 30 minute and missed entries to one card.
    for (final item in history) {
      final id = item['id']?.toString();
      final action = ReminderAction.fromHistory(id);
      if (action == null) {
        items[id ?? 'other_${items.length}'] = item;
      } else if (!deleted.contains(action.historyId)) {
        items.putIfAbsent(
          action.historyId,
          () => {...item, 'id': action.historyId},
        );
      }
    }
    final active = <String>{};
    for (var i = 0; i < 7; i++) {
      final day = DateTime(now.year, now.month, now.day - i);
      if (day.isBefore(first)) break;
      for (final slot in HivService.peekSchedulesForDate(
        AppUtils.dateKey(day),
      )) {
        final reminder = BrushReminder.from(slot);
        if (reminder == null) continue;
        final id = reminder.action.historyId;
        active.add(id);
        final existing = items[id];
        if (!slot.isCompleted && reminder.at.isAfter(now)) {
          items.remove(id);
          continue;
        }
        final completed = slot.isCompleted;
        final wasDone = existing?['status'] == 'done';
        final time =
            completed && wasDone
                ? DateTime.tryParse('${existing?['date']}') ?? now
                : completed && reminder.at.isAfter(now)
                ? now
                : reminder.at;
        if (deleted.contains(id) ||
            (cleared != null && !time.isAfter(cleared))) {
          continue;
        }
        final missed = !completed && reminder.missedAt(now);
        items[id] = {
          'id': id,
          'title': reminder.title,
          'body': reminder.body,
          'date': time.toIso8601String(),
          'status':
              completed
                  ? 'done'
                  : missed
                  ? 'missed'
                  : 'due',
        };
      }
    }
    // Remove stale cards when a routine is disabled or deleted. Retain
    // older history outside the seven-day reconciliation window.
    final oldest = DateTime(now.year, now.month, now.day - 6);
    items.removeWhere((id, _) {
      final action = ReminderAction.fromHistory(id);
      if (action == null) return false;
      final day = DateTime.parse(action.dateKey!);
      return !day.isBefore(oldest) &&
          !day.isBefore(first) &&
          !day.isAfter(now) &&
          !active.contains(id);
    });
    final updated = items.values.toList();
    if (updated.length == history.length) {
      var same = true;
      for (int i = 0; i < updated.length; i++) {
        if (!mapEquals(updated[i], history[i])) {
          same = false;
          break;
        }
      }
      if (same) return;
    }
    await HivService.replaceNotifications(updated);
  }

  static Future<void> clearDeliveredNotifications({String? historyId}) async {
    if (_setup == null) return;
    try {
      await _setup;
      final pending =
          (await _plugin.pendingNotificationRequests())
              .map((p) => p.id)
              .toSet();
      for (final item in await _plugin.getActiveNotifications()) {
        final id = item.id;
        if (id == null || pending.contains(id) || !_isBrushId(id)) continue;
        if (historyId != null) {
          final action = ReminderAction.fromHistory(historyId);
          if (action == null) continue;
          final at = DateTime.parse(action.dateKey!);
          final reminder = BrushReminder(action, at, '');
          if (!BrushReminder.leads.any(
            (lead) => reminder.requestId(lead) == id,
          )) {
            continue;
          }
        }
        await _plugin.cancel(id);
      }
    } catch (e) {
      debugPrint('Could not dismiss delivered notifications: $e');
    }
  }
}
