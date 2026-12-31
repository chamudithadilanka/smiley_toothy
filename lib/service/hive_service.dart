import 'package:flutter/foundation.dart' show Listenable;
import 'package:hive_flutter/hive_flutter.dart';
import '../core/utils/app_utils.dart';
import '../models/schedule_model.dart';
import '../models/user_model.dart';
import '../models/dental_health_model.dart';
import 'tooth_rewards.dart';

class HivService {
  static const String _userbox = 'userBox';
  static const String _scheduleBox = 'scheduleBox';
  static const String _settingsBox = 'settingsBox';
  static const String _healthBox = 'dentalHealthBox';

  static String get _brushDateKey => activityKey('brushStartDate');
  static String get _appStartKey => activityKey('appStartDate');
  static String get _notificationKey => activityKey('notifications');
  static String get _deletedNotificationsKey =>
      activityKey('deletedNotifications');
  static String get _lastClearAllKey => activityKey('lastClearAllTime');
  static const String _avatarIndexKey = 'avatarIndex';
  static String get _lastSeenNotifKey => activityKey('lastSeenNotifTime');

  static Future<void> init() async {
    await Hive.initFlutter();

    Hive.registerAdapter(UserModelAdapter());
    Hive.registerAdapter(ScheduleModelAdapter());
    Hive.registerAdapter(DentalHealthRecordAdapter());

    await Hive.openBox<UserModel>(_userbox);
    await Hive.openBox<ScheduleModel>(_scheduleBox);
    await Hive.openBox(_settingsBox);
    await Hive.openBox<DentalHealthRecord>(_healthBox);
    // Only the profile present during upgrade may keep the old shared history.
    if (!_settings.containsKey('legacyRoutineOwner')) {
      await _settings.put('legacyRoutineOwner', getUser()?.playerId ?? '');
    }
  }

  //──────────────────────────────────────────────
  // USER
  //──────────────────────────────────────────────

  static Box<UserModel> get userBox => Hive.box<UserModel>(_userbox);

  static Listenable get profileChanges => Listenable.merge([
    ToothRewards.changes,
    userBox.listenable(keys: ['currentUser']),
    _settings.listenable(keys: [_avatarIndexKey, _brushDateKey]),
  ]);

  static Future<void> saveUser(UserModel user) =>
      userBox.put('currentUser', user);

  static Future<void> logout() => userBox.delete('currentUser');

  static UserModel? getUser() {
    return userBox.get('currentUser');
  }

  static bool isRegistered() {
    return userBox.containsKey('currentUser');
  }

  // This belongs to the installation, not a particular player.
  static bool get hasSeenGuide => getBool('seenToothyGuide');
  static Future<void> markGuideSeen() => _settings.put('seenToothyGuide', true);

  // Only a new registration queues the tour. Existing profiles on upgrade
  // and subsequent registrations on the same installation stay undisturbed.
  static bool get homeTourPending => getBool('homeTourPending');
  static Future<void> queueFirstHomeTour() async {
    if (!_settings.containsKey('homeTourPending')) {
      await _settings.put('homeTourPending', true);
    }
  }

  static Future<void> finishHomeTour() => _settings.put('homeTourPending', false);

  static Future<void> saveAvatarIndex(int index) =>
      _settings.put(_avatarIndexKey, index);

  static int getAvatarIndex() {
    final index = _settings.get(_avatarIndexKey);
    return index is int ? index : 0;
  }

  //──────────────────────────────────────────────
  // SCHEDULE
  //──────────────────────────────────────────────

  static Box<ScheduleModel> get scheduleBox =>
      Hive.box<ScheduleModel>(_scheduleBox);

  static String? get _routineOwner {
    final id = Hive.isBoxOpen(_userbox) ? getUser()?.playerId : null;
    return id == null || _settings.get('legacyRoutineOwner') == id ? null : id;
  }

  static String activityKey(String key) {
    final owner = _routineOwner;
    return owner == null ? key : 'routine.$owner.$key';
  }

  static Iterable<ScheduleModel> get schedules {
    final owner = _routineOwner;
    return scheduleBox.values.where((s) => s.owner == owner);
  }

  static List<ScheduleModel> peekSchedulesForDate(String dateKey) {
    return schedules.where((s) => s.dateKey == dateKey).toList();
  }

  static List<ScheduleModel> getSchedulesForDate(String dateKey) {
    final all = peekSchedulesForDate(dateKey);

    if (all.isEmpty) {
      String morningTime = '07:00 AM';
      String nightTime = '09:00 PM';

      // Carry each routine's last duration forward without changing any
      // existing date or borrowing a duration from a future appointment.
      final preferred = dateKey.compareTo(AppUtils.dateKey(DateTime.now())) < 0
          ? null : defaultBrushMinutes;
      int lastDuration(List<ScheduleModel> sorted) =>
          preferred ??
          sorted.reversed
              .where((s) => s.dateKey.compareTo(dateKey) < 0)
              .firstOrNull
              ?.durationMinutes ??
          2;

      final morningSchedules =
          schedules.where((s) => s.title == 'Morning').toList();

      if (morningSchedules.isNotEmpty) {
        morningSchedules.sort((a, b) => a.dateKey.compareTo(b.dateKey));
        morningTime = morningSchedules.last.time;
      }

      final nightSchedules =
          schedules.where((s) => s.title == 'Night').toList();

      if (nightSchedules.isNotEmpty) {
        nightSchedules.sort((a, b) => a.dateKey.compareTo(b.dateKey));
        nightTime = nightSchedules.last.time;
      }

      final morning = ScheduleModel(
        title: 'Morning',
        time: morningTime,
        durationMinutes: lastDuration(morningSchedules),
        isEnabled: true,
        dateKey: dateKey,
      );

      final night = ScheduleModel(
        title: 'Night',
        time: nightTime,
        durationMinutes: lastDuration(nightSchedules),
        isEnabled: true,
        dateKey: dateKey,
      );

      saveSchedule(morning);
      saveSchedule(night);

      return [morning, night];
    }

    return all;
  }

  static Future<int> saveSchedule(ScheduleModel schedule) {
    schedule.owner = _routineOwner;
    return scheduleBox.add(schedule);
  }

  static void updateSchedule(ScheduleModel schedule) {
    schedule.save();
  }

  static void deleteSchedule(ScheduleModel schedule) {
    schedule.delete();
  }

  //──────────────────────────────────────────────
  // SETTINGS
  //──────────────────────────────────────────────

  static Box get _settings => Hive.box(_settingsBox);

  // A preference only applies as a date is created. Never rewrite a timer
  // that was already customized, started or completed.
  static int? get defaultBrushMinutes {
    if (!Hive.isBoxOpen(_settingsBox)) return null;
    final value = _settings.get(activityKey('defaultBrushMinutes'));
    return value is int && value >= 2 && value <= 5 ? value : null;
  }

  static Future<void> setDefaultBrushMinutes(int? value) {
    final key = activityKey('defaultBrushMinutes');
    if (value == null) return _settings.delete(key);
    RangeError.checkValueInInterval(value, 2, 5, 'minutes');
    return _settings.put(key, value);
  }

  static DateTime nextUnscheduledDay(DateTime now) {
    // Reminder scheduling can already have created several future days.
    final dates = schedules.map((s) => s.dateKey).toSet();
    var date = DateTime(now.year, now.month, now.day);
    while (dates.contains(AppUtils.dateKey(date))) {
      date = DateTime(date.year, date.month, date.day + 1);
    }
    return date;
  }

  static bool get guideMuted => getBool(activityKey('guideMuted'));
  static Future<void> setGuideMuted(bool value) =>
      _settings.put(activityKey('guideMuted'), value);

  static Future<void> setCareMuted(bool value) =>
      _settings.put(activityKey('careMuted'), value);

  //──────────────────────────────────────────────
  // GENERIC SETTINGS HELPERS
  //──────────────────────────────────────────────

  static bool getBool(String key) {
    return _settings.get(key) == true;
  }

  static void setBool(String key, bool value) {
    _settings.put(key, value);
  }

  //──────────────────────────────────────────────
  // BRUSH TRACKER
  //──────────────────────────────────────────────

  static Future<void> startNewBrush() =>
      _settings.put(_brushDateKey, DateTime.now().toIso8601String());

  static DateTime? getBrushStartDate() {
    final val = _settings.get(_brushDateKey);

    return val is String ? DateTime.tryParse(val) : null;
  }

  static bool isBrushExpired() {
    final start = getBrushStartDate();

    if (start == null) return false;

    return DateTime.now().difference(start).inDays >= 90;
  }

  static int brushDaysRemaining() {
    final start = getBrushStartDate();

    if (start == null) return 0;

    return (90 - DateTime.now().difference(start).inDays).clamp(0, 90);
  }

  static double brushProgress() {
    final start = getBrushStartDate();

    if (start == null) return 0.0;

    return (DateTime.now().difference(start).inDays / 90).clamp(0.0, 1.0);
  }

  //──────────────────────────────────────────────
  // APP START DATE
  //──────────────────────────────────────────────

  static DateTime getOrSetAppStartDate() {
    final val = _settings.get(_appStartKey);

    final saved = val is String ? DateTime.tryParse(val) : null;
    if (saved != null) return saved;
    final now = DateTime.now();
    _settings.put(_appStartKey, now.toIso8601String());

    return now;
  }

  //──────────────────────────────────────────────
  // NOTIFICATIONS
  //──────────────────────────────────────────────

  static Listenable get notificationChanges =>
      _settings.listenable(keys: [_notificationKey, _lastSeenNotifKey]);

  static List<Map<String, dynamic>> getNotifications() {
    final data = _settings.get(_notificationKey);
    if (data is! List) return [];
    return [
      for (final item in data.whereType<Map>())
        {for (final entry in item.entries) entry.key.toString(): entry.value},
    ];
  }

  static Future<void> replaceNotifications(List<Map<String, dynamic>> items) =>
      _settings.put(_notificationKey, items);

  static void saveNotification({
    required String title,
    required String body,
    String? id,
    DateTime? date,
  }) {
    final notifications = getNotifications();

    if (id != null) {
      final exists = notifications.any((element) => element['id'] == id);
      if (exists) return;
    }

    notifications.insert(0, {
      if (id != null) 'id': id,
      'title': title,
      'body': body,
      'date': (date ?? DateTime.now()).toIso8601String(),
    });

    _settings.put(_notificationKey, notifications);
  }

  static List<String> getDeletedNotificationIds() {
    final data = _settings.get(_deletedNotificationsKey);
    return data is List ? data.whereType<String>().toList() : [];
  }

  static void markNotificationDeleted(String id) {
    final deletedIds = getDeletedNotificationIds();
    if (!deletedIds.contains(id)) {
      deletedIds.add(id);
      _settings.put(_deletedNotificationsKey, deletedIds);
    }
  }

  static DateTime? getLastClearAllTime() {
    final val = _settings.get(_lastClearAllKey);
    return val is String ? DateTime.tryParse(val) : null;
  }

  static void setLastClearAllTime(DateTime time) {
    _settings.put(_lastClearAllKey, time.toIso8601String());
  }

  static Future<void> clearNotifications() => _settings.putAll({
    _notificationKey: <Map<String, dynamic>>[],
    // A session completed ahead of its scheduled time belongs to the
    // cleared history too, even when the scheduled time is still ahead.
    _deletedNotificationsKey: [
      for (final item in getNotifications())
        if (item['status'] == 'done' && item['id'] != null)
          item['id'].toString(),
    ],
    _lastClearAllKey: DateTime.now().toIso8601String(),
  });

  static Future<void> deleteNotification(Map<String, dynamic> item) {
    final notifications = getNotifications();
    final index = notifications.indexWhere(
      (e) =>
          e['id'] == item['id'] &&
          e['title'] == item['title'] &&
          e['date'] == item['date'] &&
          e['body'] == item['body'],
    );
    if (index == -1) return Future.value();
    notifications.removeAt(index);
    final id = item['id']?.toString();
    final deleted = getDeletedNotificationIds();
    if (id != null && !deleted.contains(id)) deleted.add(id);
    return _settings.putAll({
      _notificationKey: notifications,
      _deletedNotificationsKey: deleted,
    });
  }

  static Future<void> markNotificationsSeen() =>
      _settings.put(_lastSeenNotifKey, DateTime.now().toIso8601String());

  static Future<void> restoreReminders(Set<String> ids) async {
    final deleted = getDeletedNotificationIds();
    final remaining = deleted.where((id) => !ids.contains(id)).toList();
    if (deleted.length != remaining.length) {
      await _settings.put(_deletedNotificationsKey, remaining);
    }
  }

  // Suppress just this occurrence. Moving the reminder later makes it eligible again.
  static bool popupSeen(String session, DateTime time) {
    final day = time.toIso8601String().split('T').first;
    final saved = _settings.get(activityKey('missed_shown_${session}_$day'));
    return saved == true || saved == time.toIso8601String();
  }

  static Future<void> markPopupSeen(String session, DateTime time) {
    final day = time.toIso8601String().split('T').first;
    return _settings.put(
      activityKey('missed_shown_${session}_$day'),
      time.toIso8601String(),
    );
  }

  static int getUnseenNotificationCount() {
    final val = _settings.get(_lastSeenNotifKey);
    final lastSeen = val is String ? DateTime.tryParse(val) : null;
    final all = getNotifications();
    if (lastSeen == null) return all.length;
    return all.where((n) {
      final d = DateTime.tryParse(n['date']?.toString() ?? '');
      return d != null && d.isAfter(lastSeen);
    }).length;
  }
}
