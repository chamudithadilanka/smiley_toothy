import 'package:flutter/material.dart';

import '../../../custom_widgets/routine_page.dart';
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
    this.iconOnly = false,
  });

  final ScheduleModel schedule;
  final bool enabled;
  final VoidCallback onChanged;
  final Color color;
  final Widget child;
  final bool iconOnly;

  Future<void> _pick(BuildContext context) async {
    final palette = RoutinePalette();
    final minutes = await showRoutineSheet<int>(
      context: context,
      palette: palette,
      title: context.tr('duration_minutes'),
      leading: const CircleAvatar(
        radius: 23,
        backgroundColor: Colors.white24,
        child: Icon(Icons.timer_outlined, size: 27, color: Colors.white),
      ),
      builder:
          (sheet) => Padding(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 22),
            child: Row(
              children: [
                for (final value in [2, 3, 4, 5])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _choice(sheet, palette, value),
                    ),
                  ),
              ],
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

  Widget _choice(BuildContext context, RoutinePalette palette, int value) {
    final selected = value == schedule.durationMinutes;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: palette.paper,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            gradient: selected ? palette.gradient : null,
          ),
          child: InkWell(
            key: ValueKey('brush-minutes-$value'),
            onTap: () {
              if (ModalRoute.isCurrentOf(context) == true) {
                Navigator.pop(context, value);
              }
            },
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 19,
                    horizontal: 6,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$value',
                      style: TextStyle(
                        color: selected ? Colors.white : palette.accent,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (selected)
                  const Positioned(
                    right: 6,
                    top: 6,
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    const editKey = ValueKey('edit-brush-duration');
    final label = context.tr('duration_minutes');
    final icon = Icon(Icons.tune_rounded, size: 19, color: color);
    if (iconOnly) {
      // Let the surrounding card handle taps on the time and empty space.
      return Row(
        children: [
          Flexible(child: child),
          IconButton(
            key: editKey,
            tooltip: label,
            visualDensity: VisualDensity.compact,
            onPressed: () => _pick(context),
            icon: icon,
          ),
        ],
      );
    }
    return Tooltip(
      message: label,
      child: InkWell(
        key: editKey,
        borderRadius: BorderRadius.circular(14),
        onTap: () => _pick(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Flexible(child: child), const SizedBox(width: 6), icon],
        ),
      ),
    );
  }
}
