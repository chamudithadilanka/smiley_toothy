import 'package:flutter/foundation.dart' show Listenable;
import 'package:hive_flutter/hive_flutter.dart';
import '../models/schedule_model.dart';
import '../models/user_model.dart';
import '../models/dental_health_model.dart';

class HivService {
  static const String _userbox = 'userBox';
  static const String _scheduleBox = 'scheduleBox';
  static const String _settingsBox = 'settingsBox';
  static const String _healthBox = 'dentalHealthBox';
  static const String _healthProfileBox = 'dentalHealthProfileBox';

  static const String _brushDateKey = 'brushStartDate';
  static const String _appStartKey = 'appStartDate';
  static const String _notificationKey = 'notifications';
  static const String _deletedNotificationsKey = 'deletedNotifications';
  static const String _lastClearAllKey = 'lastClearAllTime';
  static const String _avatarIndexKey = 'avatarIndex';
  static const String _lastSeenNotifKey = 'lastSeenNotifTime';

  static Future<void> init() async {
    await Hive.initFlutter();

    Hive.registerAdapter(UserModelAdapter());
    Hive.registerAdapter(ScheduleModelAdapter());
    Hive.registerAdapter(DentalHealthRecordAdapter());
    Hive.registerAdapter(DentalHealthProfileAdapter());

    await Hive.openBox<UserModel>(_userbox);
    await Hive.openBox<ScheduleModel>(_scheduleBox);
    await Hive.openBox(_settingsBox);
    await Hive.openBox<DentalHealthRecord>(_healthBox);
    await Hive.openBox<DentalHealthProfile>(_healthProfileBox);
  }

  //──────────────────────────────────────────────
  // USER
  //──────────────────────────────────────────────

  static Box<UserModel> get userBox => Hive.box<UserModel>(_userbox);

  static Listenable get profileChanges => Listenable.merge([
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

  static List<ScheduleModel> peekSchedulesForDate(String dateKey) {
    return scheduleBox.values.where((s) => s.dateKey == dateKey).toList();
  }

  static List<ScheduleModel> getSchedulesForDate(String dateKey) {
    final all = scheduleBox.values.where((s) => s.dateKey == dateKey).toList();

    if (all.isEmpty) {
      String morningTime = '07:00 AM';
      String nightTime = '09:00 PM';

      final morningSchedules =
          scheduleBox.values.where((s) => s.title == 'Morning').toList();

      if (morningSchedules.isNotEmpty) {
        morningSchedules.sort((a, b) => a.dateKey.compareTo(b.dateKey));
        morningTime = morningSchedules.last.time;
      }

      final nightSchedules =
          scheduleBox.values.where((s) => s.title == 'Night').toList();

      if (nightSchedules.isNotEmpty) {
        nightSchedules.sort((a, b) => a.dateKey.compareTo(b.dateKey));
        nightTime = nightSchedules.last.time;
      }

      final morning = ScheduleModel(
        title: 'Morning',
        time: morningTime,
        durationMinutes: 2,
        isEnabled: true,
        dateKey: dateKey,
      );

      final night = ScheduleModel(
        title: 'Night',
        time: nightTime,
        durationMinutes: 2,
        isEnabled: true,
        dateKey: dateKey,
      );

      scheduleBox.add(morning);
      scheduleBox.add(night);

      return [morning, night];
    }

    return all;
  }

  static void saveSchedule(ScheduleModel schedule) {
    scheduleBox.add(schedule);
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

    if (val != null) {
      return DateTime.parse(val as String);
    }

    final now = DateTime.now();

    _settings.put(_appStartKey, now.toIso8601String());

    return now;
  }

  //──────────────────────────────────────────────
  // NOTIFICATIONS
  //──────────────────────────────────────────────

  static List<Map<String, dynamic>> getNotifications() {
    final data = _settings.get(_notificationKey);

    if (data == null) {
      return [];
    }

    return List<Map<String, dynamic>>.from(
      (data as List).map((e) => Map<String, dynamic>.from(e)),
    );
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

    print("Saved Notification: ${notifications.length}");
  }

  static List<String> getDeletedNotificationIds() {
    final data = _settings.get(_deletedNotificationsKey);
    if (data == null) return [];
    return List<String>.from(data as List);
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
    if (val == null) return null;
    return DateTime.tryParse(val as String);
  }

  static void setLastClearAllTime(DateTime time) {
    _settings.put(_lastClearAllKey, time.toIso8601String());
  }

  static void clearNotifications() {
    _settings.delete(_notificationKey);
    _settings.delete(_deletedNotificationsKey);
    setLastClearAllTime(DateTime.now());
    print("Cleared all notifications");
  }

  static void deleteNotification(Map<String, dynamic> item) {
    final notifications = getNotifications();
    notifications.removeWhere((e) =>
        e['id'] == item['id'] &&
        e['title'] == item['title'] &&
        e['date'] == item['date']);
    _settings.put(_notificationKey, notifications);

    final id = item['id'];
    if (id != null) {
      markNotificationDeleted(id as String);
    }

    print("Deleted notification: ${item['title']}");
  }

  static void markNotificationsSeen() {
    _settings.put(_lastSeenNotifKey, DateTime.now().toIso8601String());
  }

  static int getUnseenNotificationCount() {
    final val = _settings.get(_lastSeenNotifKey);
    final lastSeen = val != null ? DateTime.tryParse(val as String) : null;
    final all = getNotifications();
    if (lastSeen == null) return all.length;
    return all.where((n) {
      final d = DateTime.tryParse(n['date']?.toString() ?? '');
      return d != null && d.isAfter(lastSeen);
    }).length;
  }
}
