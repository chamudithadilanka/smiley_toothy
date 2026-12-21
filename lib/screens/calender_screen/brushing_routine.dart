import 'package:flutter/material.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/schedule_model.dart';

enum BrushAction {
  rinse('rinse', Icons.water_drop_rounded, Color(0xFF137EE4)),
  paste('toothpaste', Icons.brush_rounded, Color(0xFF8360DC)),
  left('outer_left', Icons.west_rounded, Color(0xFF009F94)),
  right('outer_right', Icons.east_rounded, Color(0xFF009F94)),
  inside('inner', Icons.flip_to_back_rounded, Color(0xFF4264D8)),
  top('chewing', Icons.swap_horiz_rounded, Color(0xFFE47B22)),
  tongue('tongue', Icons.sentiment_very_satisfied_rounded, Color(0xFFE14678)),
  finish('spit', Icons.auto_awesome_rounded, Color(0xFF008978)),
  night('finished_eating', Icons.nightlight_round, Color(0xFF7663CD)),
  floss('floss', Icons.gesture_rounded, Color(0xFFDB598B)),
  all('surfaces', Icons.sync_rounded, Color(0xFF008978));

  const BrushAction(this.id, this.icon, this.color);
  final String id;
  final IconData icon;
  final Color color;

  String get label => localization.t('step_$id');
  String get tip => localization.t('tip_$id');
}

class BrushStep {
  const BrushStep(this.action, this.start, this.end);

  final BrushAction action;
  final int start;
  final int end;
  int get seconds => end - start;
}

List<BrushStep> brushingRoutine(ScheduleModel schedule) {
  // Boundaries in the default two-minute routine. Scale cumulative times so
  // rounding never adds or loses a second on custom schedules.
  final plan = switch (schedule.title) {
    'Morning' => const {
      BrushAction.rinse: 10,
      BrushAction.paste: 20,
      BrushAction.left: 40,
      BrushAction.right: 60,
      BrushAction.inside: 80,
      BrushAction.top: 100,
      BrushAction.tongue: 110,
      BrushAction.finish: 120,
    },
    'Night' => const {
      BrushAction.night: 5,
      BrushAction.floss: 25,
      BrushAction.paste: 35,
      BrushAction.left: 55,
      BrushAction.right: 75,
      BrushAction.inside: 95,
      BrushAction.top: 110,
      BrushAction.tongue: 115,
      BrushAction.finish: 120,
    },
    _ => const {
      BrushAction.paste: 20,
      BrushAction.all: 100,
      BrushAction.finish: 120,
    },
  };
  final minutes = schedule.durationMinutes > 0 ? schedule.durationMinutes : 2;
  var start = 0;
  return plan.entries
      .map((entry) {
        final end = (entry.value * minutes / 2).round();
        final step = BrushStep(entry.key, start, end);
        start = end;
        return step;
      })
      .toList(growable: false);
}

String brushTime(int seconds) {
  final min = (seconds ~/ 60).toString().padLeft(2, '0');
  final sec = (seconds % 60).toString().padLeft(2, '0');
  return '$min:$sec';
}
