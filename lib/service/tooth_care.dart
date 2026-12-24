import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../core/utils/app_utils.dart';
import '../models/schedule_model.dart';
import '../notifications/notifications.dart';
import 'hive_service.dart';

/// The virtual wash is independent of the real brushing record. Only the
/// latest wash per session is needed, even across app restarts.
class ToothCare {
  const ToothCare._(this.plaque, this.pending, this.bothDone);

  final double plaque;
  final ScheduleModel? pending;
  final bool bothDone;

  static const _morning = 'toothWashMorning';
  static const _night = 'toothWashNight';
  static Box get _settings => Hive.box('settingsBox');

  static Listenable get changes => Listenable.merge([
    HivService.scheduleBox.listenable(),
    _settings.listenable(keys: [_morning, _night]),
  ]);

  static ToothCare today({DateTime? at}) {
    final now = at ?? DateTime.now();
    final day = AppUtils.dateKey(now);
    final slots = HivService.peekSchedulesForDate(day);
    ScheduleModel? session(String title) =>
        slots.where((s) => s.title == title && s.isEnabled).firstOrNull;
    final morning = session('Morning');
    final night = session('Night');
    final amDone = morning?.isCompleted == true;

    DateTime? washed(String key) {
      final time = _settings.get(key);
      if (time is! DateTime || AppUtils.dateKey(time.toLocal()) != day) {
        return null;
      }
      return time.toLocal();
    }

    // A completed night session supersedes an unfinished morning game.
    if (night?.isCompleted == true) {
      return washed(_night) == null
          ? ToothCare._(1, night, amDone)
          : ToothCare._(0, null, amDone);
    }
    if (!amDone) return const ToothCare._(1, null, false);
    final clean = washed(_morning);
    if (clean == null) return ToothCare._(1, morning, false);

    // Keep the fresh smile for 90 minutes. Recompute from the clock so
    // returning after hours in the background catches up instantly.
    final start = clean.add(const Duration(minutes: 90));
    final evening =
        (night == null ? null : BrushReminder.from(night)?.at) ??
        DateTime(now.year, now.month, now.day, 21);
    final span = evening.difference(start).inMinutes.clamp(60, 1440);
    final amount = (now.difference(start).inMinutes / span).clamp(0.0, 1.0);
    return ToothCare._(amount, null, false);
  }

  static bool eligible(ScheduleModel slot, {DateTime? at}) =>
      slot.isCompleted &&
      slot.isEnabled &&
      (slot.title == 'Morning' || slot.title == 'Night') &&
      slot.dateKey == AppUtils.dateKey(at ?? DateTime.now());

  static Future<void> wash(ScheduleModel slot, {DateTime? at}) async {
    final now = at ?? DateTime.now();
    if (!eligible(slot, at: now)) return;
    await _settings.put(slot.title == 'Morning' ? _morning : _night, now);
  }
}
