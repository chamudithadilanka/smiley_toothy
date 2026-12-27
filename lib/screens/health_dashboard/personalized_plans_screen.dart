import 'package:flutter/material.dart';
import '../../color_theme/profile_look.dart';
import '../../l10n/localization_service.dart';
import '../../service/dental_health_service.dart';
import '../../service/tooth_care.dart';
import '../calender_screen/schedule_details_screen.dart';
import '../tooth_care/tooth_wash_screen.dart';
import 'health_ui.dart';

int _count(RoutineDay day) =>
    day.sessions + (ToothCare.washedOn(day.date) ? 1 : 0);
String challengeStatus(RoutineDay day) =>
    localization.format('goals_today', {'n': _count(day)});

class DailyChallengesScreen extends StatelessWidget {
  const DailyChallengesScreen({super.key, this.look = ProfileLook.classic});
  final ProfileLook look;
  @override
  Widget build(BuildContext context) => HealthPage(
    title: 'daily_challenges',
    look: look,
    trackRoutine: true,
    refreshMinutes: true,
    content: (context) {
      final day = DentalHealthService.report(days: 1).days.single;
      final count = _count(day);
      final washed = ToothCare.washedOn(day.date);
      final pending = ToothCare.today().pending;
      return [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                count == 3
                    ? Icons.emoji_events_rounded
                    : Icons.flag_circle_rounded,
                color: count == 3 ? amber : look.primary,
                size: 48,
              ),
              const SizedBox(height: 8),
              Text(challengeStatus(day), style: heading),
              const SizedBox(height: 12),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: count / 3),
                duration: motion(context),
                builder:
                    (_, value, _) => LinearProgressIndicator(
                      value: value,
                      color: count == 3 ? mint : look.primary,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(12),
                      backgroundColor: look.border,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr(count == 3 ? 'goals_done' : 'goals_reset'),
                style: detail,
              ),
            ],
          ),
        ),
        Panel(
          inset: 0,
          child: Column(
            children: [
              for (final morning in [true, false])
                _routine(context, day, morning),
              HealthRow(
                Icons.bubble_chart_rounded,
                mint,
                context.tr('wash_goal'),
                subtitle: context.tr(
                  pending != null
                      ? 'wash_invite'
                      : washed
                      ? 'done'
                      : 'wash_goal_locked',
                ),
                end:
                    pending != null
                        ? null
                        : Icon(
                          washed
                              ? Icons.check_circle_rounded
                              : Icons.lock_outline_rounded,
                          color: washed ? mint : muted,
                        ),
                onTap:
                    pending == null
                        ? null
                        : () => openToothWash(context, pending),
              ),
            ],
          ),
        ),
        Text(context.tr('goals_hint'), style: detail),
      ];
    },
  );

  Widget _routine(BuildContext context, RoutineDay day, bool morning) {
    final done = morning ? day.morning : day.night;
    final slot = DentalHealthService.slot(day.date, morning);
    final disabled = slot != null && !slot.isEnabled;
    return HealthRow(
      morning ? Icons.wb_sunny_rounded : Icons.nightlight_round,
      morning ? amber : purple,
      context.tr(morning ? 'morning_routine' : 'night_routine'),
      subtitle:
          done
              ? context.tr('done')
              : disabled
              ? context.tr('routine_off')
              : slot == null
              ? context.tr('open_routine')
              : localization.time(slot.time),
      end:
          done
              ? const Icon(Icons.check_circle_rounded, color: mint)
              : disabled
              ? const Icon(Icons.pause_circle_outline, color: muted)
              : null,
      onTap:
          done || disabled
              ? null
              : () {
                if (!DateUtils.isSameDay(day.date, DateTime.now())) return;
                final current =
                    slot ??
                    DentalHealthService.slot(day.date, morning, create: true)!;
                openHealthPage(
                  context,
                  ScheduleDetailsScreen(schedule: current),
                );
              },
    );
  }
}
