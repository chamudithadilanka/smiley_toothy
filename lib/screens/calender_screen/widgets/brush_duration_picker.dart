import 'package:flutter/material.dart';

import '../../../l10n/localization_service.dart';
import '../../../models/schedule_model.dart';

/// Both timer entry points edit the same saved routine.
class BrushDurationPicker extends StatelessWidget {
  const BrushDurationPicker({
    super.key,
    required this.schedule,
    required this.enabled,
    required this.onChanged,
    required this.color,
    required this.child,
  });

  final ScheduleModel schedule;
  final bool enabled;
  final VoidCallback onChanged;
  final Color color;
  final Widget child;

  Future<void> _pick(BuildContext context) async {
    final minutes = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder:
          (context) => SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.tr('duration_minutes'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      for (final value in [2, 3, 4, 5])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              key: ValueKey('brush-minutes-$value'),
                              selected: schedule.durationMinutes == value,
                              showCheckmark: false,
                              label: Center(
                                child: Text(
                                  '$value',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              onSelected: (_) => Navigator.pop(context, value),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );
    if (!context.mounted ||
        minutes == null ||
        schedule.isCompleted ||
        minutes == schedule.durationMinutes) {
      return;
    }
    final previous = schedule.durationMinutes;
    schedule.durationMinutes = minutes;
    try {
      if (schedule.isInBox) await schedule.save();
    } catch (_) {
      schedule.durationMinutes = previous;
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('save_failed'))));
      }
      return;
    }
    if (context.mounted) onChanged();
  }

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Tooltip(
      message: context.tr('duration_minutes'),
      child: InkWell(
        key: const ValueKey('edit-brush-duration'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => _pick(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: child),
            const SizedBox(width: 6),
            Icon(Icons.tune_rounded, size: 19, color: color),
          ],
        ),
      ),
    );
  }
}
