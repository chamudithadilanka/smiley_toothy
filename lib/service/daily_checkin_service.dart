import 'package:hive_flutter/hive_flutter.dart';

class DailyCheckInService {
  static const String _strikeCountKey = 'strikeCount';
  static const String _lastCheckInKey = 'lastCheckInDate';
  static const String _totalRewardsKey = 'totalRewards';
  static const String _settingsBox = 'settingsBox';

  static Box get _settings => Hive.box(_settingsBox);

  static int getStrikeCount() {
    return _settings.get(_strikeCountKey, defaultValue: 0) as int;
  }

  static DateTime? getLastCheckInDate() {
    final val = _settings.get(_lastCheckInKey);
    if (val == null) return null;
    return DateTime.tryParse(val as String);
  }

  static int getTotalRewards() {
    return _settings.get(_totalRewardsKey, defaultValue: 0) as int;
  }

  static bool hasCheckedInToday() {
    final lastCheckIn = getLastCheckInDate();
    if (lastCheckIn == null) return false;

    final now = DateTime.now();
    return lastCheckIn.year == now.year &&
        lastCheckIn.month == now.month &&
        lastCheckIn.day == now.day;
  }

  static void performDailyCheckIn() {
    if (hasCheckedInToday()) return;

    final lastCheckIn = getLastCheckInDate();
    final now = DateTime.now();

    int currentStrikes = getStrikeCount();
    int rewards = getTotalRewards();

    // Check if it's a consecutive day
    if (lastCheckIn != null) {
      final difference = now.difference(lastCheckIn).inDays;
      if (difference == 1) {
        // Consecutive day - increase strike
        currentStrikes++;
      } else if (difference > 1) {
        // Missed days - reset strike
        currentStrikes = 1;
      }
    } else {
      // First check-in
      currentStrikes = 1;
    }

    // Award rewards based on strikes
    rewards += _getRewardForStreak(currentStrikes);

    // Save data
    _settings.put(_strikeCountKey, currentStrikes);
    _settings.put(_lastCheckInKey, now.toIso8601String());
    _settings.put(_totalRewardsKey, rewards);
  }

  static int _getRewardForStreak(int streak) {
    if (streak % 7 == 0) return 50; // Weekly bonus
    if (streak % 3 == 0) return 20; // 3-day bonus
    return 10; // Daily reward
  }

  static String getRewardMessage(int streak) {
    if (streak % 7 == 0) return '🎉 Weekly Bonus! +50 Points';
    if (streak % 3 == 0) return '🌟 3-Day Streak! +20 Points';
    return '✨ Daily Check-in! +10 Points';
  }

  static void resetStreak() {
    _settings.put(_strikeCountKey, 0);
    _settings.delete(_lastCheckInKey);
  }
}
