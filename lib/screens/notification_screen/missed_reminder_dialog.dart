import 'package:flutter/material.dart';

import '../../l10n/localization_service.dart';
import '../../notifications/notifications.dart';
import '../../notifications/reminder_navigation.dart';
import '../calender_screen/widgets/brushing_scene.dart';

enum MissedChoice { brush, reschedule }

Future<MissedChoice?> showMissedReminder(
  BuildContext context,
  BrushReminder reminder,
) {
  return showDialog<MissedChoice>(
    context: context,
    barrierColor: const Color(0x99101c43),
    builder: (_) => MissedReminderDialog(reminder: reminder),
  );
}

class MissedReminderDialog extends StatelessWidget {
  const MissedReminderDialog({super.key, required this.reminder});
  final BrushReminder reminder;

  @override
  Widget build(BuildContext context) {
    final night = reminder.action.session == 'Night';
    final slot = reminderSlot(reminder.action);
    final canEdit =
        slot != null && reminder.action.canEdit(slot, DateTime.now());
    final color = routineBlue(night);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final sceneHeight = (MediaQuery.sizeOf(context).height * .21).clamp(
      118.0,
      190.0,
    );
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      backgroundColor: routinePaper,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 402),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: sceneHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    BrushingScene(night: night, missed: true),
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: IconButton.filled(
                        tooltip: context.tr('dismiss'),
                        onPressed: () => Navigator.pop(context),
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0x330b2149),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 21),
                      ),
                    ),
                  ],
                ),
              ),
              TweenAnimationBuilder<double>(
                duration:
                    reduced ? Duration.zero : const Duration(milliseconds: 360),
                tween: Tween(begin: 0, end: 1),
                curve: Curves.easeOutCubic,
                builder:
                    (_, v, child) => Transform.translate(
                      offset: Offset(0, 14 * (1 - v)),
                      child: Opacity(opacity: v, child: child),
                    ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: .09),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 7,
                              horizontal: 14,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  night
                                      ? Icons.nightlight_round
                                      : Icons.wb_sunny_rounded,
                                  size: 17,
                                  color: color,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    context.tr(
                                      night
                                          ? 'night_routine'
                                          : 'morning_routine',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        context.tr('missed_prompt'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: routineInk,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        localization.format('missed_message', {
                          'time': localization.time(reminder.time),
                        }),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: routineMuted,
                          fontSize: 15,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed:
                            () => Navigator.pop(context, MissedChoice.brush),
                        style: FilledButton.styleFrom(
                          backgroundColor: color,
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(17),
                          ),
                        ),
                        icon: const Icon(Icons.play_circle_fill_rounded),
                        label: Text(
                          context.tr('brush_now'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      if (canEdit) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed:
                              () => Navigator.pop(
                                context,
                                MissedChoice.reschedule,
                              ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: color,
                            minimumSize: const Size(0, 48),
                            side: BorderSide(
                              color: color.withValues(alpha: .20),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17),
                            ),
                          ),
                          icon: const Icon(
                            Icons.edit_calendar_rounded,
                            size: 20,
                          ),
                          label: Text(
                            context.tr('reschedule'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
