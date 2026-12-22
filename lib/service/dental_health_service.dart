import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../core/utils/app_utils.dart';
import '../models/dental_health_model.dart';
import '../models/schedule_model.dart';
import 'hive_service.dart';

enum CarePlan {
  basic,
  advanced,
  premium;

  bool get includesFloss => this != basic;
  bool get includesTongue => this == premium;
}

class RoutineDay {
  const RoutineDay(
    this.date,
    this.morning,
    this.night,
    this.flossed,
    this.tongue,
    this.seconds,
  );

  final DateTime date;
  final bool morning, night, flossed, tongue;
  final int seconds;

  int get sessions => (morning ? 1 : 0) + (night ? 1 : 0);
  int completed(CarePlan plan) =>
      sessions +
      (plan.includesFloss && flossed ? 1 : 0) +
      (plan.includesTongue && tongue ? 1 : 0);
}

class BrushingReport {
  const BrushingReport(this.days);
  final List<RoutineDay> days;
  int get sessions => days.fold(0, (total, day) => total + day.sessions);
  int get seconds => days.fold(0, (total, day) => total + day.seconds);
  int get activeDays => days.where((day) => day.sessions > 0).length;
  int get flossDays => days.where((day) => day.flossed).length;
  int get mornings => days.where((day) => day.morning).length;
  int get nights => days.where((day) => day.night).length;
  int get tongueDays => days.where((day) => day.tongue).length;
  int get bestRun {
    var best = 0, run = 0;
    for (final day in days) {
      run = day.sessions > 0 ? run + 1 : 0;
      if (run > best) best = run;
    }
    return best;
  }
}

class DentalHealthService {
  static Box<DentalHealthRecord> get _records =>
      Hive.box<DentalHealthRecord>('dentalHealthBox');
  static Box get _settings => Hive.box('settingsBox');
  static const _planKey = 'dailyCarePlan';

  static Listenable get changes => Listenable.merge([
    _records.listenable(),
    HivService.scheduleBox.listenable(),
    _settings.listenable(keys: [_planKey, _tongueKey(DateTime.now())]),
  ]);

  static CarePlan get plan => CarePlan.values.firstWhere(
    (p) => p.name == _settings.get(_planKey),
    orElse: () => CarePlan.basic,
  );
  static Future<void> savePlan(CarePlan value) =>
      _settings.put(_planKey, value.name);
  static String _tongueKey(DateTime date) => 'tongue_${AppUtils.dateKey(date)}';

  static Future<void> setTongue(DateTime date, bool done) =>
      _settings.put(_tongueKey(date), done);

  static Future<void> setFloss(DateTime date, bool done) {
    final key = AppUtils.dateKey(date);
    final record = _records.get(key) ?? DentalHealthRecord(dateKey: key);
    record.flossed = done;
    return _records.put(key, record);
  }

  static Future<void> recordBrushing({
    required bool isMorning,
    required int durationSeconds,
    String? dateKey,
    bool flossed = false,
  }) async {
    final key = dateKey ?? AppUtils.dateKey(DateTime.now());
    final record = _records.get(key) ?? DentalHealthRecord(dateKey: key);
    final alreadyDone = isMorning ? record.morningBrushed : record.nightBrushed;
    if (!alreadyDone && durationSeconds > 0) {
      record.brushingDuration += durationSeconds;
    }
    if (isMorning) {
      record.morningBrushed = true;
    } else {
      record.nightBrushed = true;
    }
    record.flossed = record.flossed || flossed;
    await _records.put(key, record);
  }

  // Schedule-only completions (e.g. catch-up) count, but have no measured time.
  // A guided session can exist in both boxes. Count each slot only once.
  static BrushingReport report({int days = 7, DateTime? now}) {
    final end = now ?? DateTime.now();
    final slots = <String, Set<String>>{};
    for (final slot in HivService.scheduleBox.values) {
      if (slot.isCompleted) (slots[slot.dateKey] ??= {}).add(slot.title);
    }
    return BrushingReport(
      List.generate(days, (i) {
        final date = DateTime(end.year, end.month, end.day - days + i + 1);
        final key = AppUtils.dateKey(date);
        final record = _records.get(key);
        final done = slots[key] ?? const <String>{};
        return RoutineDay(
          date,
          done.contains('Morning') || (record?.morningBrushed ?? false),
          done.contains('Night') || (record?.nightBrushed ?? false),
          record?.flossed ?? false,
          _settings.get(_tongueKey(date)) == true,
          record?.brushingDuration ?? 0,
        );
      }),
    );
  }

  static ScheduleModel? slot(
    DateTime date,
    bool morning, {
    bool create = false,
  }) {
    final key = AppUtils.dateKey(date);
    final title = morning ? 'Morning' : 'Night';
    final slots = HivService.peekSchedulesForDate(key);
    for (final slot in slots) {
      if (slot.title == title) return slot;
    }
    if (!create) return null;
    if (slots.isEmpty) {
      return HivService.getSchedulesForDate(
        key,
      ).firstWhere((s) => s.title == title);
    }
    final added = ScheduleModel(
      title: title,
      time: morning ? '07:00 AM' : '09:00 PM',
      durationMinutes: 2,
      isEnabled: true,
      dateKey: key,
    );
    HivService.saveSchedule(added);
    return added;
  }
}
