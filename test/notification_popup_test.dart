import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/notifications/reminder_navigation.dart';
import 'package:smiley_toothy/screens/notification_screen/missed_reminder_dialog.dart';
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
  });
  tearDownAll(Hive.close);

  testWidgets('logout clears native alarms even before plugin startup', (
    tester,
  ) async {
    const alarms = MethodChannel('smiley/brush_alarms');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(alarms, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(alarms, null));
    await Notifications.stopBrushing();
    expect(calls.single.method, 'replace');
    expect(calls.single.arguments, isNull);
  });

  test('Android plan retains future exceptions and defaults beyond a week', () {
    final now = DateTime(2026, 12, 24, 8);
    final today = HivService.getSchedulesForDate('2026-12-24');
    today.first.isCompleted = true;
    final later = HivService.getSchedulesForDate('2027-01-24');
    later.last.time = '10:30 PM';
    later.first.isEnabled = false;
    final plan = Notifications.androidPlan(HivService.scheduleBox.values, now);
    final days = plan['days'] as Map;
    expect(days['2026-12-24']['Morning'], isNull);
    expect(days['2026-12-24']['Night']['minute'], 21 * 60);
    expect(days['2027-01-24']['Night']['minute'], 22 * 60 + 30);
    expect(days['2027-01-24']['Morning'], isNull);
    expect(plan['defaults']['Night']['minute'], 22 * 60 + 30);
    expect(plan['defaults']['Morning']['minute'], 7 * 60);
    expect(plan['reschedule'], 'Reschedule');
  });

  test(
    'grace, dismissal, changed time and newer routine control the missed popup',
    () async {
      DateTime at(int h, int m) => DateTime(2026, 12, 24, h, m);
      final slots = HivService.getSchedulesForDate('2026-12-24');
      expect(BrushReminder.missedToday(at(7, 9)), isNull);
      final morning = BrushReminder.missedToday(at(7, 10))!;
      expect(morning.action.session, 'Morning');
      await HivService.markPopupSeen('Morning', morning.at);
      expect(BrushReminder.missedToday(at(8, 0)), isNull);
      slots.first.time = '09:00 AM';
      expect(BrushReminder.missedToday(at(9, 12))!.at, at(9, 0));
      expect(BrushReminder.missedToday(at(21, 2)), isNull);
      expect(BrushReminder.missedToday(at(21, 10))!.action.session, 'Night');
      slots.last.isCompleted = true;
      expect(BrushReminder.missedToday(at(21, 15)), isNull);
      slots.last.title = 'Custom';
      slots.first.time = '25:76';
      expect(BrushReminder.missedToday(at(21, 16)), isNull);
    },
  );

  Future<void> open(WidgetTester t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder:
                (context) => TextButton(
                  onPressed: () => notificationDialog(context),
                  child: const Text('Open'),
                ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
  }

  test('clearing an early completion keeps it out of the inbox', () async {
    final slots = HivService.getSchedulesForDate(
      AppUtils.dateKey(DateTime.now()),
    );
    slots.first.isEnabled = false;
    slots.last
      ..time = '11:59 PM'
      ..isCompleted = true;
    await Notifications.syncPastNotifications();
    expect(HivService.getNotifications().single['status'], 'done');
    await HivService.clearNotifications();
    await Notifications.syncPastNotifications();
    expect(HivService.getNotifications(), isEmpty);
    expect(slots.last.isCompleted, isTrue);
  });

  testWidgets('swiping the final item stays dismissed after sync', (t) async {
    final today = HivService.getSchedulesForDate(
      AppUtils.dateKey(DateTime.now()),
    );
    today.first.time = '12:00 AM';
    today.last.isEnabled = false;
    await open(t);
    expect(find.byType(Dismissible), findsOneWidget);
    expect(HivService.getUnseenNotificationCount(), 0);
    await t.drag(find.byType(Dismissible), const Offset(-500, 0));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    await Notifications.syncPastNotifications();
    expect(HivService.getNotifications(), isEmpty);
    expect(find.text(localization.t('caught_up')), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'clear requires confirmation and does not remove future schedules',
    (t) async {
      final future = HivService.getSchedulesForDate(
        AppUtils.dateKey(DateTime.now().add(const Duration(days: 1))),
      );
      await settings.put('notifications', [
        false,
        {'id': 8, 'title': 'Hello', 'date': 'invalid'},
      ]);
      await open(t);
      await t.tap(find.text('Clear all'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
      await t.tap(find.text('Clear all'));
      await t.pumpAndSettle();
      await t.tap(find.text('Clear all').last);
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(HivService.getNotifications(), isEmpty);
      expect(Notifications.upcoming(future, DateTime.now()), hasLength(2));
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final lang in ['si', 'ta']) {
    testWidgets('compact $lang popup and inbox support larger text', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 568);
      addTearDown(t.view.reset);
      t.platformDispatcher.textScaleFactorTestValue = 1.45;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await localization.setLanguage(lang);
      final slots = HivService.getSchedulesForDate(
        AppUtils.dateKey(DateTime.now()),
      );
      slots.first.isEnabled = false;
      slots.last.time = '12:00 AM';
      await open(t);
      expect(find.text(localization.t('night_routine')), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MissedReminderDialog(
              reminder: BrushReminder.from(slots.last)!,
            ),
          ),
        ),
      );
      await t.pump();
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('brush now launches the guide even after the scheduled time', (
    t,
  ) async {
    final slots = HivService.getSchedulesForDate(
      AppUtils.dateKey(DateTime.now()),
    );
    slots.first.time = '12:00 AM';
    final reminder = BrushReminder.from(slots.first)!;
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: Text('home'))));
    final context = t.element(find.text('home'));
    final choice = showMissedReminder(context, reminder);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Brush Now'));
    expect(await choice, MissedChoice.brush);
    if (!context.mounted) fail('lost home screen');
    openReminder(context, reminder.action, startBrushing: true);
    await t.pump();
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Step 1 of 8'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
