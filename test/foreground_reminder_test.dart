import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/notifications/reminder_action.dart';
import 'package:smiley_toothy/screens/notification_screen/foreground_reminder.dart';
import 'package:smiley_toothy/service/hive_service.dart';

void main() {
  late Box settings;
  late ForegroundReminder banner;
  late ScheduleModel slot;
  late BrushReminder reminder;
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    settings = await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  setUp(() async {
    await settings.clear();
    await HivService.scheduleBox.clear();
    localization.init();
    banner = ForegroundReminder();
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    slot = HivService.getSchedulesForDate(AppUtils.dateKey(yesterday)).last;
    reminder = BrushReminder.from(slot)!;
  });
  tearDown(() {
    banner.hide();
    ReminderAction.pending.value = null;
  });

  Future<BuildContext> host(WidgetTester t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(BrushReminder.dueToday(reminder.at)?.at, reminder.at);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: Text('Home'))));
    return t.element(find.text('Home'));
  }

  testWidgets('leaves room for Android, then shows once for 15 seconds', (
    t,
  ) async {
    final context = await host(t);
    final at = reminder.at;
    void check(int seconds) => banner.check(
      context,
      reminder,
      at.add(Duration(seconds: seconds)),
      ProfileLook.ocean,
    );
    check(0);
    await t.pump(const Duration(seconds: 5));
    expect(find.text('Night Routine'), findsNothing);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Night Routine'), findsOneWidget);
    await t.pump(const Duration(seconds: 14));
    expect(find.text('Night Routine'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Night Routine'), findsNothing);
    check(8);
    await t.pump();
    expect(find.text('Night Routine'), findsNothing);
    expect(HivService.getNotifications(), isEmpty);
    expect(BrushReminder.missedToday(at.add(BrushReminder.grace)), isNotNull);
  });

  testWidgets(
    'completion, rescheduling and leaving the foreground cancel the banner',
    (t) async {
      final context = await host(t);
      void check() =>
          banner.check(context, reminder, reminder.at, ProfileLook.blossom);
      check();
      banner.hide();
      await t.pump(const Duration(seconds: 7));
      expect(find.text('Night Routine'), findsNothing);
      check();
      slot.time = '10:00 PM';
      await slot.save();
      await t.pump(const Duration(seconds: 7));
      expect(find.text('Night Routine'), findsNothing);
      reminder = BrushReminder.from(slot)!;
      check();
      await t.pump(const Duration(seconds: 6));
      expect(find.text('Night Routine'), findsOneWidget);
      slot.isCompleted = true;
      await slot.save();
      await t.pump();
      expect(find.text('Night Routine'), findsNothing);
    },
  );

  testWidgets('clearing the inbox cancels the pending morning banner', (
    t,
  ) async {
    final context = await host(t);
    final morning = BrushReminder.from(HivService.scheduleBox.values.first)!;
    banner.check(context, morning, morning.at, ProfileLook.ocean);
    await HivService.clearNotifications();
    await t.pump(const Duration(seconds: 7));
    expect(find.text('Morning Routine'), findsNothing);
  });

  for (final lang in ['en', 'si', 'ta']) {
    testWidgets('compact $lang banner supports dismiss and routine actions', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 568);
      addTearDown(t.view.reset);
      t.platformDispatcher.textScaleFactorTestValue = 1.45;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await localization.setLanguage(lang);
      final context = await host(t);
      banner.check(context, reminder, reminder.at, ProfileLook.blossom);
      await t.pump(const Duration(seconds: 6));
      await t.pump(const Duration(milliseconds: 500));
      expect(t.takeException(), isNull);
      if (lang == 'en') {
        await t.tap(find.byTooltip(localization.t('dismiss')));
        expect(ReminderAction.pending.value, isNull);
      } else {
        final edit = lang == 'si';
        await t.tap(
          find.text(localization.t(edit ? 'reschedule' : 'open_routine')),
        );
        expect(ReminderAction.pending.value?.payload, reminder.action.payload);
        expect(ReminderAction.pending.value?.edit, edit);
      }
      await t.pump();
      expect(find.text(localization.t('night_routine')), findsNothing);
    });
  }
}
