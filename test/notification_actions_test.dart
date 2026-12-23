import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/notifications/reminder_action.dart';
import 'package:smiley_toothy/notifications/reminder_navigation.dart';
import 'package:smiley_toothy/screens/calender_screen/schedule_details_screen.dart';
import 'package:smiley_toothy/screens/notification_screen/notification_screen.dart';
import 'package:smiley_toothy/service/hive_service.dart';

void main() {
  late Box settings;
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    settings = await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  setUp(() async {
    await settings.clear();
    await HivService.scheduleBox.clear();
    ReminderAction.pending.value = null;
  });
  tearDownAll(Hive.close);

  test('one reminder per slot, same ID after editing, none on completion', () {
    final schedule = HivService.getSchedulesForDate('2026-12-24').first;
    final now = DateTime(2026, 12, 23, 22);
    final original = Notifications.upcoming([schedule, schedule], now).single;
    expect(original.at, DateTime(2026, 12, 24, 7));
    schedule.time = '09:10 AM';
    final changed = Notifications.upcoming([schedule], now).single;
    expect(changed.id, original.id);
    expect(changed.at, DateTime(2026, 12, 24, 9, 10));
    expect(changed.action.canEdit(schedule, DateTime(2026, 12, 24, 15)), false);
    schedule.isCompleted = true;
    expect(Notifications.upcoming([schedule], now), isEmpty);
    expect(changed.action.canEdit(schedule, now), false);
  });

  test('both actions foreground the app and preserve the selected target', () {
    final details = Notifications.reminderDetails('Test');
    final actions = details.android!.actions!;
    expect(actions.map((a) => a.title), ['Reschedule', 'View app']);
    expect(actions.every((a) => a.showsUserInterface), true);
    expect(details.iOS!.categoryIdentifier, ReminderAction.category);
    for (final action in actions) {
      ReminderAction.receive(
        NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotificationAction,
          actionId: action.id,
          payload: 'visit:123',
        ),
      );
      expect(ReminderAction.pending.value!.visitId, '123');
      expect(ReminderAction.pending.value!.edit, action.id == 'reschedule');
    }
    expect(ReminderAction.parse('brush:2026-02-30:Night'), isNull);
    expect(ReminderAction.parse('brush:2026-03-03:Other'), isNull);
  });

  testWidgets('reschedule opens the time picker for the matching routine', (
    tester,
  ) async {
    final day = AppUtils.dateKey(DateTime.now().add(const Duration(days: 1)));
    final slot = HivService.getSchedulesForDate(day).last;
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('home'))),
    );
    openReminder(
      tester.element(find.text('home')),
      ReminderAction.brush(day, 'Night', edit: true),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(TimePickerDialog), findsOneWidget);
    expect(
      tester
          .widget<ScheduleDetailsScreen>(find.byType(ScheduleDetailsScreen))
          .schedule,
      same(slot),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('inbox combines legacy entries and view opens without editing', (
    tester,
  ) async {
    final day = AppUtils.dateKey(DateTime.now());
    final schedule = HivService.getSchedulesForDate(day).first;
    schedule.time = '12:00 AM';
    await schedule.save();
    for (final lead in ['1h', '30m']) {
      HivService.saveNotification(
        title: 'Reminder',
        body: 'Old',
        id: 'reminder_morning_${lead}_$day',
      );
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder:
                (context) => TextButton(
                  onPressed: () => notificationDialog(context),
                  child: const Text('Inbox'),
                ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Inbox'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Morning Routine'), findsOneWidget);
    await tester.tap(find.text('View app').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ScheduleDetailsScreen), findsOneWidget);
    expect(find.byType(TimePickerDialog), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
