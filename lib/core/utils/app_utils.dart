import 'package:flutter/material.dart';
import 'package:smiley_toothy/service/sound_service.dart';

/// Utility class for common helper functions
class AppUtils {
  /// Format date to readable string
  static String formatDate(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Get day name from DateTime
  static String getDayName(DateTime date) {
    const days = ['sun', 'mon', 'tue', 'wed', 'thur', 'fri', 'sat'];
    return days[date.weekday % 7];
  }

  /// Get month name from DateTime
  static String getMonthName(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[date.month - 1];
  }

  /// Create date key for comparison (YYYY-MM-DD)
  static String dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Check if date is today
  static bool isToday(DateTime date) {
    final today = DateTime.now();
    return dateKey(date) == dateKey(today);
  }

  /// Check if date is in the past
  static bool isPast(DateTime date) {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    return dateOnly.isBefore(todayOnly);
  }

  /// Check if date is in the future
  static bool isFuture(DateTime date) {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    return dateOnly.isAfter(todayOnly);
  }

  /// Show snackbar message
  static void showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Debounce function calls
  static Future<void> debounce(
    Duration duration,
    Future<void> Function() callback,
  ) async {
    await Future.delayed(duration);
    await callback();
  }

  /// Play sound effect
  static Future<void> playSound(String soundPath) async {
    await SoundService().playSound(soundPath);
  }

  /// Stop all currently playing sounds
  static Future<void> stopAllSounds() async {
    await SoundService().stopSound();
  }
}
