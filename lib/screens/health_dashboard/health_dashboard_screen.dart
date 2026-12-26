import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:flutter/material.dart';
import '../../l10n/localization_service.dart';
import '../../service/dental_health_service.dart';
import '../home_screen/widgets/animated_tooth.dart';
import '../tooth_care/care_builder.dart';
import '../tooth_care/tooth_wash_screen.dart';
import 'dentist_reminders_screen.dart';
import 'health_ui.dart';
import 'personalized_plans_screen.dart';
import 'progress_reports_screen.dart';
import 'teeth_scanner_screen.dart';

class HealthDashboardScreen extends StatelessWidget {
  const HealthDashboardScreen({super.key, this.look = ProfileLook.classic});
  final ProfileLook look;

  @override
  Widget build(BuildContext context) => HealthPage(
    title: 'dental_health',
    trackRoutine: true,
    look: look,
    content: (context) {
      final week = DentalHealthService.report();
      final today = week.days.last;
      final plan = DentalHealthService.plan;
      final total = 2 + plan.index;
      final done = today.completed(plan);
      return [
        Panel(
          inset: 0,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 12, 12),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 84,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: done / total),
                              duration: motion(context, 840),
                              curve: Curves.easeOutCubic,
                              builder:
                                  (_, v, _) => CircularProgressIndicator(
                                    value: v,
                                    strokeWidth: 8,
                                    strokeCap: StrokeCap.round,
                                    color: done == total ? mint : look.primary,
                                    backgroundColor: look.border,
                                  ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: FittedBox(
                              child: Text(
                                '${(100 * done / total).round()}%',
                                style: heading.copyWith(
                                  fontSize: 24,
                                  color: done == total ? mint : look.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.tr('today_routine'), style: heading),
                          Text(
                            '$done / $total  ·  ${context.tr('${plan.name}_care')}',
                            style: detail,
                          ),
                        ],
                      ),
                    ),
                    _Buddy(look),
                  ],
                ),
              ),
              const Divider(
                height: 12,
                indent: 16,
                endIndent: 16,
                color: Color(0xFFE6EEFA),
              ),
              RoutineRows(today, plan),
            ],
          ),
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('brushing_activity'),
                      style: heading,
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('progress_reports'),
                    onPressed:
                        () => openHealthPage(
                          context,
                          const ProgressReportsScreen(),
                        ),
                    icon: Icon(
                      Icons.arrow_forward_rounded,
                      color: look.primary,
                    ),
                  ),
                ],
              ),
              Text(
                '${context.tr('streak_week')}  ·  ${week.sessions} ${context.tr('sessions_label')}',
                style: detail,
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in week.days)
                    Expanded(
                      child: InkWell(
                        onTap: () => showDay(context, day),
                        child: Column(
                          children: [
                            Text(
                              '${day.sessions}',
                              style: tileTitle.copyWith(
                                fontSize: 12,
                                color: day.sessions > 0 ? look.primary : muted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 52,
                              width: 18,
                              alignment: Alignment.bottomCenter,
                              decoration: BoxDecoration(
                                color: const Color(0xFFECF2FE),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: TweenAnimationBuilder<double>(
                                duration: motion(context, 780),
                                curve: Curves.easeOutCubic,
                                tween: Tween(
                                  begin: 0,
                                  end: 26.0 * day.sessions,
                                ),
                                builder:
                                    (_, h, _) => Container(
                                      height: h,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors:
                                              day.sessions == 2
                                                  ? const [
                                                    Color(0xFF45DFBF),
                                                    mint,
                                                  ]
                                                  : const [
                                                    Color(0xFF63B5FF),
                                                    blue,
                                                  ],
                                        ),
                                      ),
                                    ),
                              ),
                            ),
                            const SizedBox(height: 7),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${day.date.day}/${day.date.month}',
                                style: detail.copyWith(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Text(context.tr('more_features'), style: heading),
        Panel(
          inset: 0,
          child: Column(
            children: [
              for (final (key, description, icon, color, page) in const [
                (
                  'dentist_reminders',
                  'dentist_reminders_desc',
                  Icons.calendar_month_rounded,
                  blue,
                  DentistRemindersScreen(),
                ),
                (
                  'progress_reports',
                  'progress_reports_desc',
                  Icons.insights_rounded,
                  mint,
                  ProgressReportsScreen(),
                ),
                (
                  'personalized_plans',
                  'personalized_plans_desc',
                  Icons.fact_check_rounded,
                  purple,
                  PersonalizedPlansScreen(),
                ),
                (
                  'ai_teeth_scanner',
                  'scan_teeth_desc',
                  Icons.photo_camera_rounded,
                  amber,
                  TeethScannerScreen(),
                ),
              ])
                HealthRow(
                  icon,
                  color,
                  context.tr(key),
                  subtitle: context.tr(description),
                  onTap: () => openHealthPage(context, page),
                ),
            ],
          ),
        ),
      ];
    },
  );
}

class _Buddy extends StatelessWidget {
  const _Buddy(this.look);
  final ProfileLook look;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: MediaQuery.sizeOf(context).width < 356 ? 52 : 72,
    child: CareBuilder(
      builder: (care) {
        final slot = care.pending;
        return Semantics(
          label: context.tr(
            slot != null
                ? 'wash_title'
                : care.plaque == 0
                ? 'wash_clean'
                : 'wash_mood',
          ),
          child: AnimatedTooth(
            status: care.mood,
            plaque: care.plaque,
            look: look,
            onTap: () {
              if (slot != null) openToothWash(context, slot);
            },
          ),
        );
      },
    ),
  );
}
