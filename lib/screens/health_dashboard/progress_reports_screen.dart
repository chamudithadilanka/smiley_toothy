import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/service/dental_health_service.dart';
import 'package:smiley_toothy/service/daily_checkin_service.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';

class ProgressReportsScreen extends StatefulWidget {
  const ProgressReportsScreen({super.key});

  @override
  State<ProgressReportsScreen> createState() => _ProgressReportsScreenState();
}

class _ProgressReportsScreenState extends State<ProgressReportsScreen> {
  String _selectedPeriod = 'Week';

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final stats = _getStats();
    final history = DentalHealthService.getHealthHistory(
      days: _selectedPeriod == 'Week' ? 7 : _selectedPeriod == 'Month' ? 30 : 90,
    );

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

                // Period Selector
                _buildPeriodSelector(sw, sh),
                SizedBox(height: sh * 0.03),

                // Summary Cards
                _buildSummaryCards(sw, sh, stats),
                SizedBox(height: sh * 0.03),

                // Streak Calendar
                _buildStreakCalendar(sw, sh, history),
                SizedBox(height: sh * 0.03),

                // Achievements
                _buildAchievements(sw, sh, stats),
                SizedBox(height: sh * 0.03),

                // Tips
                _buildTips(sw, sh),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> _getStats() {
    final weeklySummary = DentalHealthService.getWeeklySummary();
    final history = DentalHealthService.getHealthHistory(days: 30);

    int totalBrushes = 0;
    double avgScore = 0;
    for (final record in history) {
      if (record.morningBrushed) totalBrushes++;
      if (record.nightBrushed) totalBrushes++;
      avgScore += record.healthScore;
    }

    return {
      'total_brushes': totalBrushes,
      'avg_score': history.isNotEmpty ? avgScore / history.length : 0.0,
      'streak': weeklySummary['streak'] ?? 0,
      'consistency': weeklySummary['consistency'] ?? 0.0,
      'best_streak': DailyCheckInService.getStrikeCount(),
    };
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
                  localization.t('progress_reports'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: sw * 0.06,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  localization.t('track_journey'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: sw * 0.035,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.bar_chart_rounded,
            color: Colors.white.withValues(alpha: 0.5),
            size: sw * 0.07,
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector(double sw, double sh) {
    final periods = ['Week', 'Month', '3 Months'];

    return AnimateOnOpen(
      delay: const Duration(milliseconds: 200),
      child: Container(
        padding: EdgeInsets.all(sw * 0.01),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: periods.map((period) {
            final isSelected = _selectedPeriod == period;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedPeriod = period),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: EdgeInsets.symmetric(vertical: sh * 0.012),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? kMainLoadingIndicatorYellowdark
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    period,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isSelected ? Colors.black : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: sw * 0.035,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSummaryCards(double sw, double sh, Map<String, dynamic> stats) {
    return AnimateOnOpen(
      delay: const Duration(milliseconds: 400),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: sh * 0.015,
        crossAxisSpacing: sw * 0.03,
        childAspectRatio: 1.4,
        children: [
          _buildStatCard(
            sw,
            localization.t('total_brushes'),
            '${stats['total_brushes']}',
            Icons.brush_rounded,
            Colors.blue,
          ),
          _buildStatCard(
            sw,
            localization.t('avg_score'),
            '${(stats['avg_score'] as double).toInt()}%',
            Icons.score_rounded,
            Colors.green,
          ),
          _buildStatCard(
            sw,
            localization.t('current_streak'),
            '${stats['streak']} days',
            Icons.local_fire_department_rounded,
            Colors.orange,
          ),
          _buildStatCard(
            sw,
            localization.t('consistency'),
            '${((stats['consistency'] as double) * 100).toInt()}%',
            Icons.trending_up_rounded,
            Colors.purple,
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    double sw,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: EdgeInsets.all(sw * 0.04),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: sw * 0.06),
          SizedBox(height: sw * 0.02),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.055,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: sw * 0.028,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCalendar(double sw, double sh, List history) {
    return AnimateOnOpen(
      delay: const Duration(milliseconds: 600),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localization.t('brushing_activity'),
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
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: Column(
              children: [
                // Calendar grid
                Wrap(
                  spacing: sw * 0.015,
                  runSpacing: sh * 0.01,
                  children: List.generate(30, (i) {
                    final date = DateTime.now().subtract(Duration(days: 29 - i));
                    final hasData = history.any((r) =>
                        r.dateKey ==
                        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}');

                    return Container(
                      width: sw * 0.06,
                      height: sw * 0.06,
                      decoration: BoxDecoration(
                        color: hasData
                            ? Colors.green.withValues(alpha: 0.6)
                            : Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          '${date.day}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: sw * 0.02,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                SizedBox(height: sh * 0.02),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    SizedBox(width: sw * 0.02),
                    Text(
                      'Brushed',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: sw * 0.025,
                      ),
                    ),
                    SizedBox(width: sh * 0.03),
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    SizedBox(width: sw * 0.02),
                    Text(
                      'Missed',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: sw * 0.025,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievements(double sw, double sh, Map<String, dynamic> stats) {
    final achievements = [
      {
        'title': localization.t('first_brush'),
        'description': localization.t('first_brush_desc'),
        'icon': Icons.star_rounded,
        'color': Colors.yellow,
        'unlocked': (stats['total_brushes'] as int) >= 1,
      },
      {
        'title': localization.t('three_day_streak'),
        'description': localization.t('three_day_streak_desc'),
        'icon': Icons.local_fire_department_rounded,
        'color': Colors.orange,
        'unlocked': (stats['best_streak'] as int) >= 3,
      },
      {
        'title': localization.t('week_warrior'),
        'description': localization.t('week_warrior_desc'),
        'icon': Icons.emoji_events_rounded,
        'color': Colors.amber,
        'unlocked': (stats['best_streak'] as int) >= 7,
      },
      {
        'title': localization.t('health_champion'),
        'description': localization.t('health_champion_desc'),
        'icon': Icons.health_and_safety_rounded,
        'color': Colors.green,
        'unlocked': (stats['avg_score'] as double) >= 80,
      },
    ];

    return AnimateOnOpen(
      delay: const Duration(milliseconds: 800),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localization.t('achievements'),
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.045,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: sh * 0.015),
          ...achievements.map((a) => Container(
            margin: EdgeInsets.only(bottom: sw * 0.025),
            padding: EdgeInsets.all(sw * 0.04),
            decoration: BoxDecoration(
              color: a['unlocked'] as bool
                  ? (a['color'] as Color).withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: a['unlocked'] as bool
                    ? (a['color'] as Color).withValues(alpha: 0.4)
                    : Colors.white.withValues(alpha: 0.1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: a['unlocked'] as bool
                        ? (a['color'] as Color).withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    a['icon'] as IconData,
                    color: a['unlocked'] as bool
                        ? a['color'] as Color
                        : Colors.white.withValues(alpha: 0.3),
                    size: 24,
                  ),
                ),
                SizedBox(width: sw * 0.035),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a['title'] as String,
                        style: TextStyle(
                          color: a['unlocked'] as bool
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.5),
                          fontSize: sw * 0.038,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        a['description'] as String,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: sw * 0.028,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  a['unlocked'] as bool
                      ? Icons.check_circle
                      : Icons.lock_rounded,
                  color: a['unlocked'] as bool
                      ? Colors.green
                      : Colors.white.withValues(alpha: 0.2),
                  size: 22,
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildTips(double sw, double sh) {
    final tips = [
      'Brush for at least 2 minutes each session',
      'Replace your toothbrush every 3 months',
      'Use fluoride toothpaste for better protection',
    ];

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
                localization.t('quick_tips'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sw * 0.045,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: sh * 0.015),
          ...tips.map((tip) => Container(
            margin: EdgeInsets.only(bottom: sw * 0.02),
            padding: EdgeInsets.all(sw * 0.035),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: kMainLoadingIndicatorYellowdark,
                  size: sw * 0.04,
                ),
                SizedBox(width: sw * 0.03),
                Expanded(
                  child: Text(
                    tip,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: sw * 0.033,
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
}
