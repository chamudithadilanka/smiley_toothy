import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../core/utils/app_utils.dart';
import '../models/schedule_model.dart';
import '../notifications/notifications.dart';
import 'hive_service.dart';
import 'tooth_rewards.dart';

/// The virtual wash is independent of the real brushing record. Only the
/// latest wash per session is needed, even across app restarts.
class ToothCare {
  const ToothCare._(this.plaque, this.pending, this.bothDone);

  final double plaque;
  final ScheduleModel? pending;
  final bool bothDone;

  static String get _morning => HivService.activityKey('toothWashMorning');
  static String get _night => HivService.activityKey('toothWashNight');
  static Box get _settings => Hive.box('settingsBox');

  static Listenable get changes => Listenable.merge([
    HivService.scheduleBox.listenable(),
    _settings.listenable(keys: [_morning, _night]),
  ]);

  static bool washedOn(DateTime date) => [_morning, _night].any((key) {
    final at = _settings.get(key);
    return at is DateTime &&
        AppUtils.dateKey(at.toLocal()) == AppUtils.dateKey(date);
  });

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

    // Once the night routine is due, a leftover morning game must not
    // clean the tooth for the night routine.
    if (night?.isCompleted == true) {
      return washed(_night) == null
          ? ToothCare._(1, night, amDone)
          : ToothCare._(0, null, amDone);
    }
    final nightAt = night == null ? null : BrushReminder.from(night)?.at;
    if (nightAt != null && !now.isBefore(nightAt)) {
      return const ToothCare._(1, null, false);
    }
    if (!amDone) return const ToothCare._(1, null, false);
    final clean = washed(_morning);
    if (clean == null) {
      // The calendar's night window starts at 6 PM. Don't offer an
      // unfinished morning wash while waiting for tonight's routine.
      final waitingForNight = night != null && now.hour >= 18;
      return ToothCare._(1, waitingForNight ? null : morning, false);
    }

    // Keep the fresh smile for 90 minutes. Recompute from the clock so
    // returning after hours in the background catches up instantly.
    final start = clean.add(const Duration(minutes: 90));
    final evening = nightAt ?? DateTime(now.year, now.month, now.day, 21);
    final span = evening.difference(start).inMinutes.clamp(60, 1440);
    final amount = (now.difference(start).inMinutes / span).clamp(0.0, 1.0);
    return ToothCare._(amount, null, false);
  }

  // The game belongs to one saved, completed, unwashed routine. A stale
  // calendar card or an independently constructed model cannot unlock it.
  bool canWash(ScheduleModel slot) =>
      slot.isInBox &&
      slot.isCompleted &&
      slot.isEnabled &&
      identical(pending, slot);

  static bool eligible(ScheduleModel slot, {DateTime? at}) =>
      slot.isInBox && today(at: at).canWash(slot);

  static Future<bool> wash(ScheduleModel slot, {DateTime? at}) async {
    final now = at ?? DateTime.now();
    if (!eligible(slot, at: now)) return false;
    await _settings.putAll({
      (slot.title == 'Morning' ? _morning : _night): now,
      ...ToothRewards.washCredit,
    });
    return true;
  }
}
