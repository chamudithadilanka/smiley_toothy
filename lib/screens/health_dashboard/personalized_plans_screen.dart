import 'package:flutter/material.dart';
import '../../l10n/localization_service.dart';
import '../../service/dental_health_service.dart';
import 'health_ui.dart';

class PersonalizedPlansScreen extends StatelessWidget {
  const PersonalizedPlansScreen({super.key});

  @override
  Widget build(BuildContext context) => HealthPage(
    title: 'personalized_plans',
    trackRoutine: true,
    content: (context) {
      final plan = DentalHealthService.plan;
      final today = DentalHealthService.report(days: 1).days.single;
      return [
        Panel(
          inset: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(context.tr('choose_plan'), style: heading),
              ),
              for (final option in CarePlan.values)
                HealthRow(
                  [
                    Icons.wb_sunny_rounded,
                    Icons.gesture_rounded,
                    Icons.auto_awesome_rounded,
                  ][option.index],
                  [blue, mint, purple][option.index],
                  context.tr('${option.name}_care'),
                  subtitle: context.tr('${option.name}_care_desc'),
                  end: Icon(
                    option == plan
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: option == plan ? blue : muted,
                  ),
                  onTap: () async {
                    if (option == plan) return;
                    try {
                      await DentalHealthService.savePlan(option);
                      if (context.mounted) message(context, 'plan_saved');
                    } catch (_) {
                      if (context.mounted) {
                        message(context, 'health_save_error');
                      }
                    }
                  },
                ),
            ],
          ),
        ),
        Text(context.tr('daily_schedule'), style: heading),
        Panel(inset: 0, child: RoutineRows(today, plan)),
        Text(context.tr('routine_hint'), style: detail),
      ];
    },
  );
}
