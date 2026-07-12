import 'dart:math';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:smiley_toothy/models/dental_health_model.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/service/daily_checkin_service.dart';

class DentalHealthService {
  static const String _healthBox = 'dentalHealthBox';
  static const String _healthProfileBox = 'dentalHealthProfileBox';
  static const String _profileKey = 'healthProfile';

  static Box<DentalHealthRecord> get _healthBox_ =>
      Hive.box<DentalHealthRecord>(_healthBox);

  static Box<DentalHealthProfile> get _profileBox_ =>
      Hive.box<DentalHealthProfile>(_healthProfileBox);

  // ── Get or create today's record ──
  static DentalHealthRecord getTodayRecord() {
    final dateKey = _dateKey(DateTime.now());
    var record = _healthBox_.get(dateKey);
    if (record == null) {
      record = DentalHealthRecord(dateKey: dateKey);
      _healthBox_.put(dateKey, record);
    }
    return record;
  }

  // ── Update brushing status ──
  static void recordBrushing({
    required bool isMorning,
    required int durationSeconds,
    bool flossed = false,
  }) {
    final record = getTodayRecord();
    if (isMorning) {
      record.morningBrushed = true;
    } else {
      record.nightBrushed = true;
    }
    record.brushingDuration += durationSeconds;
    record.flossed = flossed;
    record.save();

    // Recalculate health score
    _updateHealthScore(record);
  }

  // ── ML-Based Health Score Calculation ──
  static void _updateHealthScore(DentalHealthRecord record) {
    // Feature extraction from user behavior
    final features = _extractFeatures(record);

    // ML scoring algorithm (simulates a trained model)
    final score = _calculateHealthScore(features);

    record.healthScore = score;
    record.riskLevel = _getRiskLevel(score);
    record.recommendations = _generateRecommendations(features, score);
    record.save();

    // Update profile
    _updateProfile();
  }

  // ── Feature Extraction ──
  static Map<String, double> _extractFeatures(DentalHealthRecord record) {
    return {
      // Brushing frequency (0-1)
      'morning_brushed': record.morningBrushed ? 1.0 : 0.0,
      'night_brushed': record.nightBrushed ? 1.0 : 0.0,
      'both_sessions': (record.morningBrushed && record.nightBrushed) ? 1.0 : 0.0,

      // Duration quality (0-1, optimal is 120-180 seconds)
      'duration_score': _durationScore(record.brushingDuration),

      // Flossing habit (0-1)
      'flossed': record.flossed ? 1.0 : 0.0,

      // Consistency from history
      'consistency': _getConsistencyScore(),

      // Streak bonus
      'streak_bonus': min(DailyCheckInService.getStrikeCount() / 30.0, 1.0),

      // Time of day compliance
      'time_compliance': _getTimeCompliance(),
    };
  }

  // ── Duration Quality Score ──
  static double _durationScore(int seconds) {
    if (seconds >= 120 && seconds <= 180) return 1.0; // Optimal
    if (seconds >= 90 && seconds < 120) return 0.8;  // Good
    if (seconds >= 60 && seconds < 90) return 0.6;   // Fair
    if (seconds > 180 && seconds <= 240) return 0.9;  // Slightly over
    if (seconds < 60) return 0.3;                      // Too short
    return 0.4; // Too long
  }

  // ── Consistency Score (last 7 days) ──
  static double _getConsistencyScore() {
    final now = DateTime.now();
    int completedDays = 0;
    int totalDays = min(7, now.day); // Days since month start

    for (int i = 0; i < totalDays; i++) {
      final date = now.subtract(Duration(days: i));
      final key = _dateKey(date);
      final record = _healthBox_.get(key);
      if (record != null && (record.morningBrushed || record.nightBrushed)) {
        completedDays++;
      }
    }

    return totalDays > 0 ? completedDays / totalDays : 0.0;
  }

  // ── Time Compliance ──
  static double _getTimeCompliance() {
    final schedules = HivService.getSchedulesForDate(_dateKey(DateTime.now()));
    if (schedules.isEmpty) return 0.5;

    int compliant = 0;
    for (final schedule in schedules) {
      if (schedule.isCompleted) compliant++;
    }

    return compliant / schedules.length;
  }

  // ── ML Health Score Calculation ──
  static double _calculateHealthScore(Map<String, double> features) {
    // Weighted scoring model (simulates trained ML weights)
    const weights = {
      'morning_brushed': 0.15,
      'night_brushed': 0.15,
      'both_sessions': 0.20,
      'duration_score': 0.15,
      'flossed': 0.10,
      'consistency': 0.15,
      'streak_bonus': 0.05,
      'time_compliance': 0.05,
    };

    double score = 0.0;
    for (final entry in weights.entries) {
      score += (features[entry.key] ?? 0.0) * entry.value;
    }

    // Apply non-linear transformation (sigmoid-like)
    score = 100.0 / (1.0 + exp(-5.0 * (score - 0.5)));

    // Clamp to valid range
    return score.clamp(0.0, 100.0);
  }

  // ── Risk Level ──
  static String _getRiskLevel(double score) {
    if (score >= 75) return 'low';
    if (score >= 50) return 'medium';
    return 'high';
  }

  // ── Generate Recommendations ──
  static List<String> _generateRecommendations(
    Map<String, double> features,
    double score,
  ) {
    final recommendations = <String>[];

    if (features['morning_brushed'] == 0) {
      recommendations.add('🌅 Brush in the morning to remove overnight bacteria');
    }
    if (features['night_brushed'] == 0) {
      recommendations.add('🌙 Brush at night to prevent cavities while sleeping');
    }
    if (features['duration_score'] != null && features['duration_score']! < 0.8) {
      recommendations.add('⏱️ Brush for at least 2 minutes for optimal cleaning');
    }
    if (features['flossed'] == 0) {
      recommendations.add('🧵 Floss daily to clean between teeth');
    }
    if (features['consistency'] != null && features['consistency']! < 0.7) {
      recommendations.add('📅 Maintain a consistent brushing schedule');
    }
    if (score < 50) {
      recommendations.add('⚠️ Your dental health needs attention - brush twice daily');
    }
    if (score >= 75) {
      recommendations.add('✨ Great job! Keep up the excellent oral hygiene');
    }

    return recommendations.take(3).toList();
  }

  // ── Update Health Profile ──
  static void _updateProfile() {
    final profile = getProfile();
    final records = _healthBox_.values.toList();

    if (records.isEmpty) {
      // No records yet — generate default recommendations
      profile.overallScore = 0.0;
      profile.averageScore = 0.0;
      profile.totalBrushingDays = 0;
      profile.streakDays = DailyCheckInService.getStrikeCount();
      profile.riskLevel = 'high';
      profile.topRecommendations = [
        '🌅 Start your day by brushing in the morning',
        '🌙 Don\'t forget to brush before bed',
        '🪥 Brush for at least 2 minutes each session',
      ];
      profile.lastUpdated = DateTime.now();
      profile.categoryScores = {
        'brushing_frequency': 0.0,
        'duration_quality': 0.0,
        'flossing_habit': 0.0,
        'consistency': 0.0,
      };
      profile.save();
      return;
    }

    // Calculate statistics
    double totalScore = 0;
    int brushingDays = 0;

    for (final record in records) {
      totalScore += record.healthScore;
      if (record.morningBrushed || record.nightBrushed) {
        brushingDays++;
      }
    }

    profile.overallScore = records.last.healthScore;
    profile.averageScore = totalScore / records.length;
    profile.totalBrushingDays = brushingDays;
    profile.streakDays = DailyCheckInService.getStrikeCount();
    profile.riskLevel = _getRiskLevel(profile.overallScore);
    profile.topRecommendations = records.last.recommendations;
    profile.lastUpdated = DateTime.now();

    // Category scores
    profile.categoryScores = {
      'brushing_frequency': _getConsistencyScore() * 100,
      'duration_quality': _durationScore(records.last.brushingDuration) * 100,
      'flossing_habit': records.last.flossed ? 100.0 : 0.0,
      'consistency': _getConsistencyScore() * 100,
    };

    profile.save();
  }

  // ── Get Health Profile ──
  static DentalHealthProfile getProfile() {
    var profile = _profileBox_.get(_profileKey);
    if (profile == null) {
      profile = DentalHealthProfile();
      _profileBox_.put(_profileKey, profile);
    }
    return profile;
  }

  // ── Get Health History ──
  static List<DentalHealthRecord> getHealthHistory({int days = 30}) {
    final now = DateTime.now();
    final records = <DentalHealthRecord>[];

    for (int i = 0; i < days; i++) {
      final date = now.subtract(Duration(days: i));
      final key = _dateKey(date);
      final record = _healthBox_.get(key);
      if (record != null) {
        records.add(record);
      }
    }

    return records;
  }

  // ── Get Weekly Summary ──
  static Map<String, dynamic> getWeeklySummary() {
    final history = getHealthHistory(days: 7);

    int brushedDays = 0;
    double avgScore = 0;
    int totalDuration = 0;

    for (final record in history) {
      if (record.morningBrushed || record.nightBrushed) brushedDays++;
      avgScore += record.healthScore;
      totalDuration += record.brushingDuration;
    }

    return {
      'brushed_days': brushedDays,
      'average_score': history.isNotEmpty ? avgScore / history.length : 0.0,
      'total_duration': totalDuration,
      'consistency': brushedDays / 7.0,
      'streak': DailyCheckInService.getStrikeCount(),
    };
  }

  // ── Helper: Date Key ──
  static String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
