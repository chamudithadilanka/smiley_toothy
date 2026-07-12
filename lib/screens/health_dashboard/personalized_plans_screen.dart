import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/service/dental_health_service.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';

class PersonalizedPlansScreen extends StatefulWidget {
  const PersonalizedPlansScreen({super.key});

  @override
  State<PersonalizedPlansScreen> createState() => _PersonalizedPlansScreenState();
}

class _PersonalizedPlansScreenState extends State<PersonalizedPlansScreen> {
  String _selectedPlan = 'basic';

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final profile = DentalHealthService.getProfile();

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

                // Current Status
                _buildCurrentStatus(sw, sh, profile),
                SizedBox(height: sh * 0.03),

                // Plan Selector
                _buildPlanSelector(sw, sh),
                SizedBox(height: sh * 0.03),

                // Plan Details
                _buildPlanDetails(sw, sh),
                SizedBox(height: sh * 0.03),

                // Daily Schedule
                _buildDailySchedule(sw, sh),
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
                  localization.t('personalized_plans'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: sw * 0.06,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  localization.t('custom_plan'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: sw * 0.035,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStatus(double sw, double sh, dynamic profile) {
    return AnimateOnOpen(
      delay: const Duration(milliseconds: 200),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(sw * 0.05),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.orange.withValues(alpha: 0.25),
              Colors.orange.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.5), width: 2),
        ),
        child: Column(
          children: [
            Icon(
              Icons.psychology_rounded,
              color: Colors.orange,
              size: sw * 0.1,
            ),
            SizedBox(height: sh * 0.02),
            Text(
              localization.t('your_current_level'),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: sw * 0.035,
              ),
            ),
            SizedBox(height: sh * 0.01),
            Text(
              _getLevelName(profile.overallScore),
              style: TextStyle(
                color: Colors.white,
                fontSize: sw * 0.06,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: sh * 0.01),
            Text(
              'Score: ${profile.overallScore.toInt()}%',
              style: TextStyle(
                color: Colors.orange,
                fontSize: sw * 0.04,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getLevelName(double score) {
    if (score >= 80) return 'Expert';
    if (score >= 60) return 'Intermediate';
    if (score >= 40) return 'Beginner';
    return 'Starter';
  }

  Widget _buildPlanSelector(double sw, double sh) {
    final plans = [
      {
        'id': 'basic',
        'name': localization.t('basic_care'),
        'description': localization.t('basic_care_desc'),
        'icon': Icons.cleaning_services_rounded,
        'color': Colors.blue,
      },
      {
        'id': 'advanced',
        'name': localization.t('advanced_care'),
        'description': localization.t('advanced_care_desc'),
        'icon': Icons.shield_rounded,
        'color': Colors.green,
      },
      {
        'id': 'premium',
        'name': localization.t('premium_care'),
        'description': localization.t('premium_care_desc'),
        'icon': Icons.diamond_rounded,
        'color': Colors.purple,
      },
    ];

    return AnimateOnOpen(
      delay: const Duration(milliseconds: 400),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localization.t('choose_plan'),
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.045,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: sh * 0.015),
          ...plans.map((plan) {
            final isSelected = _selectedPlan == plan['id'];
            final color = plan['color'] as Color;
            return GestureDetector(
              onTap: () => setState(() => _selectedPlan = plan['id'] as String),
              child: Container(
                margin: EdgeInsets.only(bottom: sw * 0.025),
                padding: EdgeInsets.all(sw * 0.04),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? color : Colors.white.withValues(alpha: 0.15),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        plan['icon'] as IconData,
                        color: color,
                        size: 26,
                      ),
                    ),
                    SizedBox(width: sw * 0.035),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan['name'] as String,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: sw * 0.04,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            plan['description'] as String,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: sw * 0.03,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Icon(Icons.check_circle, color: color, size: 24)
                    else
                      Icon(
                        Icons.radio_button_unchecked,
                        color: Colors.white.withValues(alpha: 0.3),
                        size: 24,
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPlanDetails(double sw, double sh) {
    final planData = _getPlanData();

    return AnimateOnOpen(
      delay: const Duration(milliseconds: 600),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localization.t('plan_features'),
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.045,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: sh * 0.015),
          ...planData['features'].map((feature) => Container(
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
                  color: Colors.green,
                  size: sw * 0.045,
                ),
                SizedBox(width: sw * 0.03),
                Expanded(
                  child: Text(
                    feature,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: sw * 0.035,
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

  Map<String, dynamic> _getPlanData() {
    switch (_selectedPlan) {
      case 'advanced':
        return {
          'features': [
            'Everything in Basic Care',
            'Flossing reminders twice daily',
            'Tongue cleaning guide',
            'Mouthwash recommendations',
            'Weekly progress reports',
          ],
        };
      case 'premium':
        return {
          'features': [
            'Everything in Advanced Care',
            'AI teeth scanning analysis',
            'Personalized brushing techniques',
            'Diet recommendations for teeth',
            'Dentist appointment scheduling',
            'Priority health insights',
          ],
        };
      default:
        return {
          'features': [
            'Morning & night brushing reminders',
            '2-minute timer for each session',
            'Basic health score tracking',
            'Streak monitoring',
          ],
        };
    }
  }

  Widget _buildDailySchedule(double sw, double sh) {
    final schedule = _getDailySchedule();

    return AnimateOnOpen(
      delay: const Duration(milliseconds: 800),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localization.t('daily_schedule'),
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
              children: schedule.map((item) {
                final time = item['time'] as String;
                final activity = item['activity'] as String;
                final icon = item['icon'] as IconData;

                return Padding(
                  padding: EdgeInsets.only(bottom: sw * 0.03),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: kMainLoadingIndicatorYellowdark.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, color: kMainLoadingIndicatorYellowdark, size: 18),
                      ),
                      SizedBox(width: sw * 0.03),
                      Text(
                        time,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: sw * 0.03,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(width: sw * 0.03),
                      Expanded(
                        child: Text(
                          activity,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: sw * 0.035,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getDailySchedule() {
    switch (_selectedPlan) {
      case 'advanced':
        return [
          {'time': '7:00 AM', 'activity': 'Morning brushing (2 min)', 'icon': Icons.wb_sunny_rounded},
          {'time': '7:05 AM', 'activity': 'Tongue cleaning (30 sec)', 'icon': Icons.cleaning_services_rounded},
          {'time': '12:00 PM', 'activity': 'After lunch floss', 'icon': Icons.linear_scale_rounded},
          {'time': '9:00 PM', 'activity': 'Night brushing (2 min)', 'icon': Icons.nightlight_round},
          {'time': '9:05 PM', 'activity': 'Mouthwash rinse (30 sec)', 'icon': Icons.water_drop_rounded},
        ];
      case 'premium':
        return [
          {'time': '6:30 AM', 'activity': 'AI teeth scan', 'icon': Icons.camera_alt_rounded},
          {'time': '7:00 AM', 'activity': 'Morning brushing (2 min)', 'icon': Icons.wb_sunny_rounded},
          {'time': '7:05 AM', 'activity': 'Tongue cleaning (30 sec)', 'icon': Icons.cleaning_services_rounded},
          {'time': '12:00 PM', 'activity': 'After lunch floss', 'icon': Icons.linear_scale_rounded},
          {'time': '3:00 PM', 'activity': 'Healthy snack reminder', 'icon': Icons.apple_rounded},
          {'time': '9:00 PM', 'activity': 'Night brushing (2 min)', 'icon': Icons.nightlight_round},
          {'time': '9:05 PM', 'activity': 'Mouthwash + floss', 'icon': Icons.water_drop_rounded},
        ];
      default:
        return [
          {'time': '7:00 AM', 'activity': 'Morning brushing (2 min)', 'icon': Icons.wb_sunny_rounded},
          {'time': '9:00 PM', 'activity': 'Night brushing (2 min)', 'icon': Icons.nightlight_round},
        ];
    }
  }
}
