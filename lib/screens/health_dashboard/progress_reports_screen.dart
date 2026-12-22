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
                  ('flossing', Icons.gesture_rounded, day.flossed),
                  ('tongue_clean', Icons.cleaning_services_rounded, day.tongue),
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

class ProgressReportsScreen extends StatefulWidget {
  const ProgressReportsScreen({super.key});
  @override
  State<ProgressReportsScreen> createState() => _ProgressReportsScreenState();
}

class _ProgressReportsScreenState extends State<ProgressReportsScreen> {
  int period = 7;

  @override
  Widget build(BuildContext context) => HealthPage(
    title: 'progress_reports',
    trackRoutine: true,
    content: (context) {
      final report = DentalHealthService.report(days: period);
      final run = report.bestRun;
      return [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<int>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: blue,
                  selectedForegroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFDDE6FA)),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                segments: [
                  for (final n in [7, 30, 90])
                    ButtonSegment(
                      value: n,
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          context.tr('period_days').replaceAll('{n}', '$n'),
                        ),
                      ),
                    ),
                ],
                selected: {period},
                onSelectionChanged: (v) => setState(() => period = v.first),
              ),
              const SizedBox(height: 12),
              Text(
                '${shortDate(report.days.first.date)} – ${shortDate(report.days.last.date)}',
                style: detail,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stat(context, 'total_brushes', '${report.sessions}', blue),
                  _stat(context, 'active_days', '${report.activeDays}', mint),
                  _stat(context, 'best_run', '$run', purple),
                ],
              ),
              const Divider(height: 28),
              Text(
                "${context.tr('timed_brushing')}   ${report.seconds == 0 ? '—' : _elapsed(report.seconds)}",
                style: tileTitle,
              ),
              for (final (label, count, color) in [
                ('morning_routine', report.mornings, blue),
                ('night_routine', report.nights, purple),
                ('flossing', report.flossDays, mint),
                if (report.tongueDays > 0 ||
                    DentalHealthService.plan.includesTongue)
                  ('tongue_clean', report.tongueDays, amber),
              ]) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Text(context.tr(label), style: detail)),
                    Text(
                      '$count / $period',
                      style: tileTitle.copyWith(color: color, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: count / period),
                  duration: motion(context),
                  builder:
                      (_, value, _) => LinearProgressIndicator(
                        value: value,
                        color: color,
                        minHeight: 7,
                        backgroundColor: const Color(0xFFEAF1FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                ),
              ],
              if (report.mornings != report.nights) ...[
                const SizedBox(height: 14),
                Text(
                  context.tr(
                    report.mornings < report.nights
                        ? 'review_morning'
                        : 'review_night',
                  ),
                  style: detail,
                ),
              ],
            ],
          ),
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('brushing_activity'), style: heading),
              const SizedBox(height: 6),
              Text(
                context.tr(report.sessions == 0 ? 'no_brushes' : 'tap_date'),
                style: detail,
              ),
              const SizedBox(height: 14),
              for (var row = 0; row < period; row += 7)
                Row(
                  children: [
                    for (var i = row; i < row + 7; i++)
                      Expanded(
                        child:
                            i >= period
                                ? const SizedBox.shrink()
                                : _date(context, report.days[i]),
                      ),
                  ],
                ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  for (var n = 0; n <= 2; n++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(radius: 6, backgroundColor: _colors[n]),
                        const SizedBox(width: 4),
                        Text('$n', style: detail),
                      ],
                    ),
                  Text(context.tr('sessions_label'), style: detail),
                ],
              ),
            ],
          ),
        ),
        Text(context.tr('achievements'), style: heading),
        Panel(
          inset: 0,
          child: Column(
            children: [
              for (final (key, n) in const [
                ('first_brush', 1),
                ('three_day_streak', 3),
                ('week_warrior', 7),
              ])
                HealthRow(
                  Icons.emoji_events_rounded,
                  run >= n ? amber : muted,
                  context.tr(key),
                  subtitle: context.tr('${key}_desc'),
                  end: Icon(
                    run >= n
                        ? Icons.check_circle_rounded
                        : Icons.lock_outline_rounded,
                    color: run >= n ? mint : muted,
                  ),
                ),
            ],
          ),
        ),
      ];
    },
  );

  Widget _stat(BuildContext context, String key, String value, Color color) =>
      Expanded(
        child: Column(
          children: [
            Text(value, style: heading.copyWith(fontSize: 25, color: color)),
            Text(context.tr(key), style: detail, textAlign: TextAlign.center),
          ],
        ),
      );

  static const _colors = [Color(0xFFEDF2FC), blue, mint];
  Widget _date(BuildContext context, RoutineDay day) => Padding(
    padding: const EdgeInsets.all(2),
    child: Material(
      color: _colors[day.sessions],
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () => showDay(context, day),
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 44,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${day.date.day}/${day.date.month}',
                semanticsLabel:
                    '${shortDate(day.date)}, ${day.sessions} ${context.tr('sessions_label')}',
                style: TextStyle(
                  color: day.sessions == 0 ? muted : Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
