import 'package:flutter/material.dart';

import '../l10n/localization_service.dart';
import '../models/schedule_model.dart';
import '../screens/calender_screen/schedule_details_screen.dart';
import '../screens/health_dashboard/dentist_reminders_screen.dart';
import '../service/hive_service.dart';
import 'reminder_action.dart';

ScheduleModel? reminderSlot(ReminderAction action) {
  if (action.dateKey == null) return null;
  return HivService.peekSchedulesForDate(
    action.dateKey!,
  ).where((s) => s.title == action.session).firstOrNull;
}

/// Use the same route for the system tray and the in-app inbox.
Future<void> openReminder(
  BuildContext context,
  ReminderAction action, {
  bool startBrushing = false,
}) async {
  final Widget page;
  if (action.visitId != null) {
    page = DentistRemindersScreen(
      editVisitId: action.edit ? action.visitId : null,
    );
  } else {
    final slot = reminderSlot(action);
    if (slot == null ||
        !slot.isEnabled ||
        (action.edit && !action.canEdit(slot, DateTime.now())) ||
        (startBrushing &&
            (slot.isCompleted ||
                !DateUtils.isSameDay(
                  DateTime.tryParse(slot.dateKey),
                  DateTime.now(),
                )))) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('alert_expired'))));
      return;
    }
    page = ScheduleDetailsScreen(
      schedule: slot,
      openTimePicker: action.edit,
      fromReminder: true,
      startImmediately: startBrushing,
    );
  }
  final reduced = MediaQuery.disableAnimationsOf(context);
  await Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration:
          reduced ? Duration.zero : const Duration(milliseconds: 320),
      reverseTransitionDuration:
          reduced ? Duration.zero : const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder:
          (_, animation, _, child) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .055),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
    ),
  );
}
