import '../../color_theme/profile_look.dart';
import 'package:flutter/material.dart';
import '../../l10n/localization_service.dart';
import '../../service/dental_health_service.dart';
import 'health_ui.dart';

String _elapsed(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

void showDay(BuildContext context, RoutineDay day) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    builder:
        (context) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(shortDate(day.date), style: heading),
                for (final (key, icon, done) in [
                  ('morning_routine', Icons.wb_sunny_rounded, day.morning),
                  ('night_routine', Icons.nightlight_round, day.night),
                ])
                  HealthRow(
                    icon,
                    done ? mint : muted,
                    context.tr(key),
                    end: Icon(
                      done ? Icons.check_circle_rounded : Icons.remove_rounded,
                      color: done ? mint : muted,
                      semanticLabel: context.tr(done ? 'done' : 'not_logged'),
                    ),
                  ),
                HealthRow(
                  Icons.timer_outlined,
                  blue,
                  context.tr('timed_brushing'),
                  subtitle:
                      day.seconds == 0
                          ? context.tr('not_logged')
                          : _elapsed(day.seconds),
                ),
              ],
            ),
          ),
        ),
  );
}

class WeeklyActivityScreen extends StatefulWidget {
  const WeeklyActivityScreen({super.key, this.look = ProfileLook.classic});
  final ProfileLook look;
  @override
  State<WeeklyActivityScreen> createState() => _WeeklyActivityScreenState();
}

class _WeeklyActivityScreenState extends State<WeeklyActivityScreen> {
  int offset = 0;
  @override
  Widget build(BuildContext context) => HealthPage(
    title: 'weekly_summary',
    trackRoutine: true,
    look: widget.look,
    content: (context) {
      final now = DateTime.now();
      final end = DateTime(now.year, now.month, now.day - offset * 7);
      final report = DentalHealthService.report(now: end);
      final start = report.days.first.date;
      return [
        Panel(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: context.tr('previous_week'),
                    onPressed: () => setState(() => offset++),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      '${localization.date(start, 'd MMM')} – ${localization.date(end, 'd MMM y')}',
                      textAlign: TextAlign.center,
                      style: tileTitle,
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('next_week'),
                    onPressed:
                        offset == 0 ? null : () => setState(() => offset--),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              WeekStrip(report),
              const SizedBox(height: 10),
              Text(
                context.tr(report.sessions == 0 ? 'no_brushes' : 'tap_date'),
                style: detail,
                textAlign: TextAlign.center,
              ),
              if (offset != 0)
                TextButton(
                  onPressed: () => setState(() => offset = 0),
                  child: Text(context.tr('latest_week')),
                ),
            ],
          ),
        ),
        Panel(
          inset: 0,
          child: Column(
            children: [
              for (final (label, value, icon, color) in [
                (
                  'total_brushes',
                  '${report.sessions}',
                  Icons.auto_awesome_rounded,
                  blue,
                ),
                (
                  'active_days',
                  '${report.activeDays} / 7',
                  Icons.calendar_today_rounded,
                  mint,
                ),
                (
                  'best_run',
                  localization.format('period_days', {'n': report.bestRun}),
                  Icons.local_fire_department_rounded,
                  amber,
                ),
                (
                  'timed_brushing',
                  report.seconds == 0
                      ? context.tr('not_logged')
                      : _elapsed(report.seconds),
                  Icons.timer_rounded,
                  purple,
                ),
              ])
                HealthRow(icon, color, context.tr(label), subtitle: value),
            ],
          ),
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (label, count, color) in [
                ('morning_routine', report.mornings, blue),
                ('night_routine', report.nights, purple),
              ]) ...[
                Row(
                  children: [
                    Expanded(child: Text(context.tr(label), style: tileTitle)),
                    Text('$count / 7', style: detail),
                  ],
                ),
                const SizedBox(height: 7),
                LinearProgressIndicator(
                  value: count / 7,
                  color: color,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(9),
                  backgroundColor: color.withValues(alpha: .12),
                ),
                const SizedBox(height: 12),
              ],
              Text(context.tr('timer_note'), style: detail),
            ],
          ),
        ),
      ];
    },
  );
}

class WeekStrip extends StatelessWidget {
  const WeekStrip(this.report, {super.key});
  final BrushingReport report;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final day in report.days)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Material(
              color: const [Color(0xffedf2fc), blue, mint][day.sessions],
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => showDay(context, day),
                borderRadius: BorderRadius.circular(12),
                child: Semantics(
                  label:
                      '${shortDate(day.date)}, ${day.sessions} ${context.tr("sessions_label")}',
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 2,
                    ),
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${day.date.day}/${day.date.month}',
                            style: TextStyle(
                              color: day.sessions == 0 ? muted : Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${day.sessions}',
                          style: TextStyle(
                            color: day.sessions == 0 ? muted : Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
