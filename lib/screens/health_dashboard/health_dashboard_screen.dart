import 'dart:math';
import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/service/dental_health_service.dart';
import 'package:smiley_toothy/models/dental_health_model.dart';
import 'package:smiley_toothy/screens/health_dashboard/teeth_scanner_screen.dart';
import 'package:smiley_toothy/screens/health_dashboard/progress_reports_screen.dart';
import 'package:smiley_toothy/screens/health_dashboard/dentist_reminders_screen.dart';
import 'package:smiley_toothy/screens/health_dashboard/personalized_plans_screen.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';

class HealthDashboardScreen extends StatefulWidget {
  const HealthDashboardScreen({super.key});

  @override
  State<HealthDashboardScreen> createState() => _HealthDashboardScreenState();
}

class _HealthDashboardScreenState extends State<HealthDashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _scoreController;
  late Animation<double> _scoreAnimation;
  late AnimationController _pulseController;

  DentalHealthProfile? _profile;
  Map<String, dynamic>? _weeklySummary;
  List<Map<String, dynamic>> _chartData = [];

  @override
  void initState() {
    super.initState();
    _loadData();

    _scoreController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scoreAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _scoreController, curve: Curves.easeOutCubic),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _scoreController.forward();
  }

  void _loadData() {
    final history = DentalHealthService.getHealthHistory(days: 7);
    final now = DateTime.now();

    // Pre-compute chart data to avoid firstWhere in build()
    final chartData = List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      final dateKey = _dateKey(date);
      final record = history.firstWhere(
        (r) => r.dateKey == dateKey,
        orElse: () => DentalHealthRecord(dateKey: dateKey),
      );
      return {
        'score': record.healthScore,
        'day': _getDayLabel(date),
        'isToday': i == 6,
      };
    });

    setState(() {
      _profile = DentalHealthService.getProfile();
      _weeklySummary = DentalHealthService.getWeeklySummary();
      _chartData = chartData;
    });
  }

  @override
  void dispose() {
    _scoreController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Color _getScoreColor(double score) {
    if (score >= 75) return Colors.green;
    if (score >= 50) return Colors.orange;
    return Colors.red;
  }

  String _getScoreLabel(double score) {
    if (score >= 90) return 'Excellent';
    if (score >= 75) return 'Very Good';
    if (score >= 60) return 'Good';
    if (score >= 40) return 'Fair';
    return 'Needs Improvement';
  }

  String _getRiskEmoji(String risk) {
    switch (risk) {
      case 'low':
        return '😊';
      case 'medium':
        return '😐';
      case 'high':
        return '😟';
      default:
        return '🤔';
    }
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final profile = _profile;
    final summary = _weeklySummary;

    if (profile == null || summary == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              kMainBackgroundBlueNormal,
              kMainBackgroundBlueDark,
              kMainBackgroundBlueDark,
            ],
            radius: 1.2,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: sw * 0.05,
              vertical: sh * 0.02,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                _buildHeader(sw, sh),
                SizedBox(height: sh * 0.03),

                // Health Score Circle
                _buildHealthScoreCircle(sw, sh, profile),
                SizedBox(height: sh * 0.03),

                // Risk Level & Streak
                _buildRiskAndStreak(sw, sh, profile, summary),
                SizedBox(height: sh * 0.03),

                // Category Scores
                _buildCategoryScores(sw, sh, profile),
                SizedBox(height: sh * 0.03),

                // Weekly Chart
                _buildWeeklyChart(sw, sh),
                SizedBox(height: sh * 0.03),

                // Recommendations
                _buildRecommendations(sw, sh, profile),
                SizedBox(height: sh * 0.03),

                // Coming Soon
                _buildComingSoon(sw, sh),
                SizedBox(height: sh * 0.04),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(double sw, double sh) {
    return AnimateOnOpen(
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: EdgeInsets.all(sw * 0.02),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: sw * 0.06,
              ),
            ),
          ),
          SizedBox(width: sw * 0.04),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localization.t('dental_health'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: sw * 0.06,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  localization.t('ai_analysis'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: sw * 0.035,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: sw * 0.03,
              vertical: sh * 0.008,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome,
                  color: kMainLoadingIndicatorYellowdark,
                  size: sw * 0.04,
                ),
                SizedBox(width: sw * 0.01),
                Text(
                  localization.t('ai_analysis'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: sw * 0.03,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthScoreCircle(double sw, double sh, DentalHealthProfile profile) {
    return AnimateOnOpen(
      delay: const Duration(milliseconds: 200),
      child: Center(
        child: AnimatedBuilder(
          animation: Listenable.merge([_scoreAnimation, _pulseController]),
          builder: (context, child) {
            final score = profile.overallScore * _scoreAnimation.value;
            final color = _getScoreColor(score);
            final pulse = 1.0 + (_pulseController.value * 0.02);

            return Transform.scale(
              scale: pulse,
              child: Container(
                width: sw * 0.45,
                height: sw * 0.45,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      color.withValues(alpha: 0.3),
                      color.withValues(alpha: 0.1),
                    ],
                  ),
                  border: Border.all(
                    color: color,
                    width: 4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${score.toInt()}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: sw * 0.12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _getScoreLabel(score),
                      style: TextStyle(
                        color: color,
                        fontSize: sw * 0.035,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: sh * 0.005),
                    Text(
                      localization.t('health_score'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: sw * 0.028,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRiskAndStreak(
    double sw,
    double sh,
    DentalHealthProfile profile,
    Map<String, dynamic> summary,
  ) {
    return AnimateOnOpen(
      delay: const Duration(milliseconds: 400),
      child: Row(
        children: [
          // Risk Level
          Expanded(
            child: Container(
              padding: EdgeInsets.all(sw * 0.04),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        _getRiskEmoji(profile.riskLevel),
                        style: TextStyle(fontSize: sw * 0.06),
                      ),
                      SizedBox(width: sw * 0.02),
                      Text(
                        localization.t('risk_level'),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: sw * 0.03,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: sh * 0.01),
                  Text(
                    profile.riskLevel.toUpperCase(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: sw * 0.045,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: sw * 0.03),
          // Streak
          Expanded(
            child: Container(
              padding: EdgeInsets.all(sw * 0.04),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '🔥',
                        style: TextStyle(fontSize: sw * 0.06),
                      ),
                      SizedBox(width: sw * 0.02),
                      Text(
                        localization.t('streak'),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: sw * 0.03,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: sh * 0.01),
                  Text(
                    '${summary['streak']} Days',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: sw * 0.045,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryScores(double sw, double sh, DentalHealthProfile profile) {
    final categories = [
      {'name': 'Brushing', 'score': profile.categoryScores['brushing_frequency'] ?? 0, 'icon': '🪥'},
      {'name': 'Duration', 'score': profile.categoryScores['duration_quality'] ?? 0, 'icon': '⏱️'},
      {'name': 'Flossing', 'score': profile.categoryScores['flossing_habit'] ?? 0, 'icon': '🧵'},
      {'name': 'Consistency', 'score': profile.categoryScores['consistency'] ?? 0, 'icon': '📅'},
    ];

    return AnimateOnOpen(
      delay: const Duration(milliseconds: 600),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localization.t('category_scores'),
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.045,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: sh * 0.015),
          ...categories.map((cat) => _buildCategoryBar(
            sw,
            cat['name'] as String,
            cat['score'] as double,
            cat['icon'] as String,
          )),
        ],
      ),
    );
  }

  Widget _buildCategoryBar(double sw, String name, double score, String icon) {
    final color = _getScoreColor(score);

    return Padding(
      padding: EdgeInsets.only(bottom: sw * 0.03),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: TextStyle(fontSize: sw * 0.04)),
              SizedBox(width: sw * 0.02),
              Text(
                name,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sw * 0.035,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Text(
                '${score.toInt()}%',
                style: TextStyle(
                  color: color,
                  fontSize: sw * 0.035,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: sw * 0.015),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(double sw, double sh) {
    return AnimateOnOpen(
      delay: const Duration(milliseconds: 800),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localization.t('weekly_trend'),
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.045,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: sh * 0.015),
          Container(
            padding: EdgeInsets.all(sw * 0.04),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: _chartData.map((data) {
                final score = data['score'] as double;
                final day = data['day'] as String;
                final isToday = data['isToday'] as bool;
                final height = (score / 100) * (sh * 0.12);
                final color = _getScoreColor(score);

                return Column(
                  children: [
                    Container(
                      width: sw * 0.08,
                      height: max(height, 4),
                      decoration: BoxDecoration(
                        color: isToday
                            ? color
                            : color.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    SizedBox(height: sw * 0.015),
                    Text(
                      day,
                      style: TextStyle(
                        color: isToday
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.5),
                        fontSize: sw * 0.025,
                        fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendations(double sw, double sh, DentalHealthProfile profile) {
    return AnimateOnOpen(
      delay: const Duration(milliseconds: 1000),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lightbulb_rounded,
                color: kMainLoadingIndicatorYellowdark,
                size: sw * 0.05,
              ),
              SizedBox(width: sw * 0.02),
              Text(
                localization.t('ai_recommendations'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sw * 0.045,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: sh * 0.015),
          ...profile.topRecommendations.map((rec) => Container(
            margin: EdgeInsets.only(bottom: sw * 0.025),
            padding: EdgeInsets.all(sw * 0.04),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    rec,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: sw * 0.035,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  String _getDayLabel(DateTime date) {
    final days = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    return days[date.weekday % 7];
  }

  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Widget _buildComingSoon(double sw, double sh) {
    final features = [
      {
        'icon': Icons.camera_alt_rounded,
        'title': localization.t('ai_teeth_scanner'),
        'description': localization.t('scan_teeth_desc'),
        'color': Colors.purple,
        'screen': const TeethScannerScreen(),
      },
      {
        'icon': Icons.analytics_rounded,
        'title': localization.t('progress_reports'),
        'description': localization.t('progress_reports_desc'),
        'color': Colors.blue,
        'screen': const ProgressReportsScreen(),
      },
      {
        'icon': Icons.calendar_month_rounded,
        'title': localization.t('dentist_reminders'),
        'description': localization.t('dentist_reminders_desc'),
        'color': Colors.teal,
        'screen': const DentistRemindersScreen(),
      },
      {
        'icon': Icons.psychology_rounded,
        'title': localization.t('personalized_plans'),
        'description': localization.t('personalized_plans_desc'),
        'color': Colors.orange,
        'screen': const PersonalizedPlansScreen(),
      },
    ];

    return AnimateOnOpen(
      delay: const Duration(milliseconds: 1200),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localization.t('more_features'),
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.045,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: sh * 0.015),
          ...features.map((feature) => GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => feature['screen'] as Widget,
                ),
              );
            },
            child: _buildComingSoonCard(
              sw,
              sh,
              feature['icon'] as IconData,
              feature['title'] as String,
              feature['description'] as String,
              feature['color'] as Color,
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildComingSoonCard(
    double sw,
    double sh,
    IconData icon,
    String title,
    String description,
    Color color,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: sw * 0.025),
      padding: EdgeInsets.all(sw * 0.04),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 22,
            ),
          ),
          SizedBox(width: sw * 0.035),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: sw * 0.038,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: sh * 0.003),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: sw * 0.028,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios_rounded,
            color: Colors.white.withValues(alpha: 0.4),
            size: 16,
          ),
        ],
      ),
    );
  }
}
