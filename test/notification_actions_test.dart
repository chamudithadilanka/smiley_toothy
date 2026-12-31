import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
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
    localization.init();
    ReminderAction.pending.value = null;
  });
  tearDownAll(Hive.close);

  test('one routine per slot, same ID after editing, none on completion', () {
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

  test('both sessions send two advance alerts and the due alert', () async {
    final day = DateTime(2026, 12, 24);
    final slots = HivService.getSchedulesForDate('2026-12-24');
    final reminders = Notifications.upcoming(slots, day);
    final alerts = reminders.expand((r) => r.alertsAfter(day)).toList();
    expect(alerts.map((e) => e.at), [
      for (final minutes in [360, 390, 420, 1200, 1230, 1260])
        day.add(Duration(minutes: minutes)),
    ]);
    expect(alerts.map((e) => e.id).toSet(), hasLength(6));
    expect(alerts[0].body, contains('1 hour'));
    expect(alerts[1].body, contains('30 minutes'));
    for (final language in ['en', 'si', 'ta']) {
      await localization.setLanguage(language);
      final plan = Notifications.androidPlan(slots, day);
      final night = plan['days']['2026-12-24']['Night'];
      expect(night['title'], localization.t('night_routine'));
      expect(night['time'], localization.time('09:00 PM'));
      for (final lead in BrushReminder.leads) {
        final caption = plan['captions']['$lead'];
        expect(caption['bubble'], localization.t('bubble_$lead'));
        expect(caption['bubble'], isNot(contains('bubble_')));
        expect(caption['compact'], isNot(contains('brush_short_')));
        expect(caption['full'], isNot(contains('🦷')));
        expect(
          night[lead == 0 ? 'body' : 'before$lead'],
          contains(caption['full']),
        );
      }
      expect(
        plan['defaults']['Morning']['title'],
        localization.t('morning_routine'),
      );
      for (final lead in [60, 30]) {
        expect(night['before$lead'], contains(localization.time('09:00 PM')));
        expect(
          night['before$lead'],
          contains(localization.t('brush_in_$lead')),
        );
        expect(night['before$lead'], isNot(contains('brush_in_')));
      }
    }
  });

  test('editing skips past leads and keeps request IDs stable', () {
    final morning = HivService.getSchedulesForDate('2026-12-24').first;
    final now = DateTime(2026, 12, 24, 6, 15);
    final first = BrushReminder.from(morning)!.alertsAfter(now).toList();
    expect(first.map((e) => e.at), [
      DateTime(2026, 12, 24, 6, 30),
      DateTime(2026, 12, 24, 7),
    ]);
    morning.time = '08:45 AM';
    final edited = BrushReminder.from(morning)!.alertsAfter(now).toList();
    expect(edited.skip(1).map((e) => e.id), first.map((e) => e.id));
    expect(edited.first.at, DateTime(2026, 12, 24, 7, 45));
    morning.isEnabled = false;
    expect(Notifications.upcoming([morning], now), isEmpty);
  });

  test(
    'custom schedules can cross midnight without repeating or mixing actions',
    () async {
      final now = DateTime(2026, 12, 23, 22);
      final slots = [
        for (final minute in ['10', '20'])
          ScheduleModel(
            title: 'Extra',
            time: '12:$minute AM',
            durationMinutes: 2,
            isEnabled: true,
            dateKey: '2026-12-24',
          ),
      ];
      for (final s in slots) {
        await HivService.saveSchedule(s);
      }
      final reminders = Notifications.upcoming(slots, now);
      expect(reminders, hasLength(2));
      expect(
        reminders.first.alertsAfter(now).first.at,
        DateTime(2026, 12, 23, 23, 10),
      );
      final plan = Notifications.androidPlan(slots, now);
      expect(plan['customDays'], hasLength(2));
      expect(plan['defaults'], isEmpty);
      for (var i = 0; i < slots.length; i++) {
        final r = reminders[i];
        final action = ReminderAction.parse(r.action.payload, edit: true)!;
        expect(reminderSlot(action), same(slots[i]));
        expect(action.canEdit(slots[i], now), isTrue);
        expect(plan['days']['2026-12-24'][action.session]['id'], r.id);
        expect(
          plan['days']['2026-12-24'][action.session]['title'],
          slots[i].title,
        );
      }
      slots.first.isCompleted = true;
      expect(Notifications.androidPlan(slots, now)['customDays'], hasLength(1));
    },
  );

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
