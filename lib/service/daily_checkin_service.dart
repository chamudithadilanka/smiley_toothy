import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'player_store.dart';

class DailyStreak {
  const DailyStreak({
    required this.count,
    required this.points,
    required this.lastCheckIn,
    required this.today,
    required this.recentDays,
    required this.todayReward,
  });

  final int count;
  final int points;
  final DateTime? lastCheckIn;
  // UTC midnight is a label for a local calendar date, not a check-in instant.
  final DateTime today;
  final Set<DateTime> recentDays;
  final int todayReward;

  bool get checkedIn => recentDays.contains(today);
}

class DailyCheckInService {
  static String get _count => playerKey('strikeCount');
  static String get _last => playerKey('lastCheckInDate');
  static String get _points => playerKey('totalRewards');
  static String get _recent => playerKey('recentCheckInDays');
  static String get _award => playerKey('lastCheckInReward');
  static String get _best => playerKey('bestCheckIn');
  static int get best =>
      _number(_best) > _number(_count) ? _number(_best) : _number(_count);
  static Box get _settings => Hive.box('settingsBox');
  static Listenable get changes => _settings.listenable(
    keys: [_count, _last, _points, _recent, _award, _best],
  );

  // Only the highest applicable reward is paid on a given day.
  static const rewards = {1: 10, 3: 20, 7: 50, 30: 200};

  static int rewardFor(int days) {
    if (days <= 0) return 0;
    return rewards.entries.where((entry) => days % entry.key == 0).last.value;
  }

  static DateTime _day(DateTime local) =>
      DateTime.utc(local.year, local.month, local.day);

  static DateTime? getLastCheckInDate() {
    final value = _settings.get(_last);
    if (value is DateTime) return value.toLocal();
    return value is String ? DateTime.tryParse(value)?.toLocal() : null;
  }

  static int _number(String key) {
    final value = _settings.get(key);
    return value is int && value > 0 ? value : 0;
  }

  static int getTotalRewards() => _number(_points);

  static int getStrikeCount({DateTime? now}) {
    final last = getLastCheckInDate();
    if (last == null) return 0;
    final gap = _day(now ?? DateTime.now()).difference(_day(last)).inDays;
    if (gap > 1) return 0;
    // A valid date still proves one check-in if a legacy count is absent.
    final count = _number(_count);
    return count == 0 ? 1 : count;
  }

  static bool hasCheckedInToday({DateTime? now}) {
    final last = getLastCheckInDate();
    return last != null && _day(last) == _day(now ?? DateTime.now());
  }

  static DailyStreak read({DateTime? now}) {
    final local = now ?? DateTime.now();
    final today = _day(local);
    final last = getLastCheckInDate();
    final stored = _settings.get(_recent);
    final days = <DateTime>{};
    if (stored is List) {
      for (final stamp in stored.whereType<int>()) {
        days.add(DateTime.fromMillisecondsSinceEpoch(stamp, isUtc: true));
      }
    }
    // Older installations only have the end date and consecutive count.
    if (last != null && stored is! List) {
      final end = _day(last);
      final known = _number(_count).clamp(1, 7);
      for (var i = 0; i < known; i++) {
        days.add(end.subtract(Duration(days: i)));
      }
    }
    days.removeWhere(
      (day) => day.isAfter(today) || today.difference(day).inDays >= 7,
    );
    return DailyStreak(
      count: getStrikeCount(now: local),
      points: getTotalRewards(),
      today: today,
      recentDays: days,
      lastCheckIn: last,
      todayReward: hasCheckedInToday(now: local) ? _number(_award) : 0,
    );
  }

  /// Returns the newly awarded points. Reopening or moving the clock back
  /// must never award the same calendar day twice.
  static Future<int> performDailyCheckIn({DateTime? now}) async {
    final local = now ?? DateTime.now();
    final last = getLastCheckInDate();
    if (last != null && !_day(local).isAfter(_day(last))) return 0;
    final previous = read(now: local);
    final count = previous.count + 1;
    final reward = rewardFor(count);
    final dates = {...previous.recentDays, previous.today};

    // Hive updates its in-memory values together before the first await.
    await _settings.putAll({
      _count: count,
      _best: count > best ? count : best,
      _last: local.toIso8601String(),
      _points: previous.points + reward,
      _award: reward,
      _recent: dates.map((day) => day.millisecondsSinceEpoch).toList(),
    });
    return reward;
  }

  static Future<void> resetStreak() =>
      _settings.deleteAll([_count, _last, _recent, _award]);
}
