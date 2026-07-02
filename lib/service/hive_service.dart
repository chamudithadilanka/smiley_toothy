import 'package:hive_flutter/hive_flutter.dart';
import '../models/schedule_model.dart';
import '../models/user_model.dart';

class HivService {
  static const String _userbox      = 'userBox';
  static const String _scheduleBox  = 'scheduleBox';
  static const String _settingsBox  = 'settingsBox';
  static const String _brushDateKey = 'brushStartDate';
  static const String _appStartKey  = 'appStartDate';

  static Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(UserModelAdapter());
    Hive.registerAdapter(ScheduleModelAdapter());
    await Hive.openBox<UserModel>(_userbox);
    await Hive.openBox<ScheduleModel>(_scheduleBox);
    await Hive.openBox(_settingsBox);
  }

  // ────────────────────────────────────────────────
  // USER
  // ────────────────────────────────────────────────
  static Box<UserModel> get userBox => Hive.box<UserModel>(_userbox);

  static void saveUser(UserModel user) => userBox.put('currentUser', user);
  static UserModel? getUser()          => userBox.get('currentUser');
  static bool isRegistered()           => userBox.containsKey('currentUser');

  // ────────────────────────────────────────────────
  // SCHEDULE
  // ────────────────────────────────────────────────
  static Box<ScheduleModel> get scheduleBox =>
      Hive.box<ScheduleModel>(_scheduleBox);

  /// Read-only — does NOT create schedules. Safe to call while scrolling.
  static List<ScheduleModel> peekSchedulesForDate(String dateKey) {
    return scheduleBox.values
        .where((s) => s.dateKey == dateKey)
        .toList();
  }

  /// Full fetch — creates default Morning + Night if none exist for that date.
  static List<ScheduleModel> getSchedulesForDate(String dateKey) {
    final all = scheduleBox.values
        .where((s) => s.dateKey == dateKey)
        .toList();

    if (all.isEmpty) {
      final morning = ScheduleModel(
        title:           'Morning',
        time:            '07:00 AM',
        durationMinutes: 2,
        isEnabled:       true,
        dateKey:         dateKey,
      );
      final night = ScheduleModel(
        title:           'Night',
        time:            '09:00 PM',
        durationMinutes: 2,
        isEnabled:       true,
        dateKey:         dateKey,
      );
      scheduleBox.add(morning);
      scheduleBox.add(night);
      return [morning, night];
    }

    return all;
  }

  static void updateSchedule(ScheduleModel schedule) => schedule.save();

  // ────────────────────────────────────────────────
  // BRUSH TRACKER
  // ────────────────────────────────────────────────
  static Box get _settings => Hive.box(_settingsBox);

  static void startNewBrush() =>
      _settings.put(_brushDateKey, DateTime.now().toIso8601String());

  static DateTime? getBrushStartDate() {
    final val = _settings.get(_brushDateKey);
    if (val == null) return null;
    return DateTime.tryParse(val as String);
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

  // ────────────────────────────────────────────────
  // APP START DATE
  // ────────────────────────────────────────────────
  static DateTime getOrSetAppStartDate() {
    final val = _settings.get(_appStartKey);
    if (val != null) return DateTime.parse(val as String);
    final now = DateTime.now();
    _settings.put(_appStartKey, now.toIso8601String());
    return now;
  }
}