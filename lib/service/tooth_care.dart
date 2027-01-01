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
  const ToothCare._(
    this.plaque,
    this.pending,
    this.bothDone, {
    this.friendSlot,
    this.asleep = false,
    this.normalAt,
    this.sadAt,
  });

  final double plaque;
  final ScheduleModel? pending;
  final bool bothDone;
  // Play is cosmetic. Only a pending wash can earn coins or clean the dashboard.
  final ScheduleModel? friendSlot;
  final bool asleep;
  // The launcher can follow the same mood changes while Flutter is paused.
  static const sadThreshold = .62;
  final DateTime? normalAt;
  final DateTime? sadAt;

  static String get _morning => HivService.activityKey('toothWashMorning');
  static String get _night => HivService.activityKey('toothWashNight');
  static String get _bedtime => HivService.activityKey('toothBedtime');
  static Box get _settings => Hive.box('settingsBox');

  static Listenable get changes => Listenable.merge([
    HivService.scheduleBox.listenable(),
    _settings.listenable(keys: [_morning, _night, _bedtime]),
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
      if (washed(_night) == null) return ToothCare._(1, night, amDone);
      final asleep = _settings.get(_bedtime) == day;
      return ToothCare._(
        0,
        null,
        amDone,
        friendSlot: night,
        asleep: asleep,
        sadAt: DateTime(now.year, now.month, now.day + 1, asleep ? 6 : 0),
      );
    }
    // Keep the previous night's bed through midnight, but never cover a
    // new morning session. Early risers can wake the tooth themselves.
    if (!amDone && now.hour < 6) {
      final yesterday = AppUtils.dateKey(
        DateTime(now.year, now.month, now.day - 1),
      );
      final lastWash = _settings.get(_night);
      final sunrise = morning == null ? null : BrushReminder.from(morning)?.at;
      if (_settings.get(_bedtime) == yesterday &&
          lastWash is DateTime &&
          AppUtils.dateKey(lastWash.toLocal()) == yesterday &&
          (sunrise == null || now.isBefore(sunrise))) {
        final previous =
            HivService.peekSchedulesForDate(yesterday)
                .where(
                  (slot) =>
                      slot.title == 'Night' &&
                      slot.isEnabled &&
                      slot.isCompleted,
                )
                .firstOrNull;
        if (previous != null) {
          final six = DateTime(now.year, now.month, now.day, 6);
          return ToothCare._(
            0,
            null,
            false,
            friendSlot: previous,
            asleep: true,
            sadAt: sunrise != null && sunrise.isBefore(six) ? sunrise : six,
          );
        }
      }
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
    // Plaque uses whole minutes, so the first nonzero value is minute one.
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final sad = [
      start.add(Duration(minutes: (span * sadThreshold).ceil())),
      if (nightAt != null) nightAt,
      midnight,
    ].reduce((a, b) => a.isBefore(b) ? a : b);
    return ToothCare._(
      amount,
      null,
      false,
      friendSlot: amount == 0 ? morning : null,
      normalAt: amount == 0 ? start.add(const Duration(minutes: 1)) : null,
      sadAt: sad,
    );
  }

  static Future<bool> setAsleep(
    ScheduleModel slot,
    bool value, {
    DateTime? at,
  }) async {
    final care = today(at: at);
    if (slot.title != 'Night' || !identical(care.friendSlot, slot)) {
      return false;
    }
    if (value) {
      await _settings.put(_bedtime, slot.dateKey);
    } else {
      await _settings.delete(_bedtime);
    }
    return true;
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
