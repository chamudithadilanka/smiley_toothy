import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../core/utils/app_utils.dart';
import '../models/dental_health_model.dart';
import '../models/schedule_model.dart';
import '../notifications/notifications.dart';
import 'hive_service.dart';

enum BrushDayStatus { full, partial, missed, pending, none }

class HistorySession {
  const HistorySession(this.name, this.time, this.status);
  final String name;
  final String? time;
  final BrushDayStatus status;
}

class HistoryDay {
  const HistoryDay(this.sessions);
  final List<HistorySession> sessions;

  int get done => sessions.where((s) => s.status == BrushDayStatus.full).length;
  int get pending =>
      sessions.where((s) => s.status == BrushDayStatus.pending).length;
  BrushDayStatus get status {
    if (sessions.isEmpty) return BrushDayStatus.none;
    if (done == sessions.length) return BrushDayStatus.full;
    if (done > 0) return BrushDayStatus.partial;
    if (pending > 0) return BrushDayStatus.pending;
    return BrushDayStatus.missed;
  }
}

/// A read-only snapshot of one player's timers and scheduled sessions.
class BrushHistory {
  BrushHistory._(this.start, this.today, this.days);

  final DateTime start, today;
  final Map<DateTime, HistoryDay> days;
  int completed = 0, due = 0, streak = 0, best = 0;

  int get totalDays =>
      DateUtils.dateOnly(
        today,
      ).copyWith(isUtc: true).difference(start.copyWith(isUtc: true)).inDays +
      1;

  int count(BrushDayStatus status) =>
      status == BrushDayStatus.none
          ? totalDays - days.length
          : days.values.where((day) => day.status == status).length;

  static Listenable get changes => Listenable.merge([
    HivService.scheduleBox.listenable(),
    HivService.userBox.listenable(),
    if (Hive.isBoxOpen('dentalHealthBox'))
      Hive.box<DentalHealthRecord>('dentalHealthBox').listenable(),
  ]);

  static BrushHistory read(DateTime now) {
    final records =
        Hive.isBoxOpen('dentalHealthBox')
            ? Hive.box<DentalHealthRecord>('dentalHealthBox')
            : null;
    return calculate(
      now: now,
      start: HivService.getOrSetAppStartDate(),
      schedules: HivService.schedules,
      records:
          records?.values.where(
            (r) => r.key == HivService.activityKey(r.dateKey),
          ) ??
          const [],
    );
  }

  HistoryDay day(DateTime date) =>
      days[DateUtils.dateOnly(date)] ?? const HistoryDay([]);

  static BrushHistory calculate({
    required DateTime now,
    required DateTime start,
    required Iterable<ScheduleModel> schedules,
    Iterable<DentalHealthRecord> records = const [],
  }) {
    final today = DateUtils.dateOnly(now);
    var first = start.isAfter(today) ? today : DateUtils.dateOnly(start);
    final grouped = <DateTime, List<HistorySession>>{};
    DateTime? dateFor(String key) {
      final date = DateTime.tryParse(key);
      if (date == null ||
          date.isAfter(today) ||
          AppUtils.dateKey(date) != key) {
        return null;
      }
      if (date.isBefore(first)) first = date;
      return date;
    }

    // A guided morning/night can exist in both boxes. Merge it into the
    // schedule, preserving the planned time. Custom entries stay separate.
    void add(DateTime date, HistorySession entry) {
      final list = grouped.putIfAbsent(date, () => []);
      if (entry.name == 'Morning' || entry.name == 'Night') {
        final i = list.indexWhere((s) => s.name == entry.name);
        if (i >= 0) {
          if (entry.status == BrushDayStatus.full) {
            list[i] = HistorySession(
              entry.name,
              list[i].time ?? entry.time,
              entry.status,
            );
          }
          return;
        }
      }
      list.add(entry);
    }

    for (final slot in schedules) {
      if (!slot.isEnabled) continue;
      final date = dateFor(slot.dateKey);
      if (date == null) continue;
      final expired =
          date.isBefore(today) ||
          (BrushReminder.from(slot, includeCustom: true)?.missedAt(now) ??
              false);
      add(
        date,
        HistorySession(
          slot.title,
          slot.time,
          slot.isCompleted
              ? BrushDayStatus.full
              : expired
              ? BrushDayStatus.missed
              : BrushDayStatus.pending,
        ),
      );
    }
    for (final record in records) {
      if (!record.morningBrushed && !record.nightBrushed) continue;
      final date = dateFor(record.dateKey);
      if (date == null) continue;
      if (record.morningBrushed) {
        add(date, const HistorySession('Morning', null, BrushDayStatus.full));
      }
      if (record.nightBrushed) {
        add(date, const HistorySession('Night', null, BrushDayStatus.full));
      }
    }
    final result = BrushHistory._(
      first,
      today,
      grouped.map((date, items) => MapEntry(date, HistoryDay(items))),
    );
    int run = 0;
    DateTime? last;
    for (final date in result.days.keys.toList()..sort()) {
      final day = result.days[date]!;
      result.completed += day.done;
      result.due += day.sessions.length - day.pending;
      if (day.status != BrushDayStatus.full) continue;
      run = last == DateTime(date.year, date.month, date.day - 1) ? run + 1 : 1;
      if (run > result.best) result.best = run;
      last = date;
    }
    // Today can still be completed. Don't lose yesterday's run at midnight.
    if (last == today ||
        last == DateTime(today.year, today.month, today.day - 1)) {
      result.streak = run;
    }
    return result;
  }
}
