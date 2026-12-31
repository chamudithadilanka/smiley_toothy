import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/screens/calender_screen/widgets/add_custom_schedule_sheet.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/screens/calender_screen/calender_screen.dart';
import 'package:smiley_toothy/screens/calender_screen/widgets/schedule_card.dart';

void main() {
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    Hive.registerAdapter(UserModelAdapter());
    await Hive.openBox<UserModel>('userBox', bytes: Uint8List(0));
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  setUp(() async {
    await HivService.userBox.clear();
    await Hive.box('settingsBox').clear();
    await Hive.box<ScheduleModel>('scheduleBox').clear();
  });

  testWidgets('a completed night unlocks editing just the next morning', (
    t,
  ) async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    await Hive.box('settingsBox').put('native_brush_alarms', true);
    final plans = <Map<String, dynamic>>[];
    const channel = MethodChannel('smiley/brush_alarms');
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'replace') {
        plans.add(jsonDecode(call.arguments as String));
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 568);
    addTearDown(t.view.reset);
    final now = DateTime.now();
    String key(int offset) =>
        AppUtils.dateKey(DateTime(now.year, now.month, now.day + offset));
    final today = HivService.getSchedulesForDate(key(0));
    final tomorrow = HivService.getSchedulesForDate(key(1));
    final morning = tomorrow.first;
    morning.time = '08:15 AM';
    morning.durationMinutes = 4;
    await morning.save();
    await t.pumpWidget(const MaterialApp(home: CalenderScreen()));
    await t.pump(const Duration(seconds: 1));
    final plan = find.text(localization.t('plan_morning'));
    expect(plan, findsNothing);
    today.last.isCompleted = true;
    await today.last.save();
    await t.pump();
    expect(plan, findsOneWidget);

    Future<void> choose(TimeOfDay? time) async {
      await t.tap(plan);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      final picker = find.byType(TimePickerDialog);
      expect(
        t.widget<TimePickerDialog>(picker).initialTime,
        const TimeOfDay(hour: 8, minute: 15),
      );
      Navigator.pop(t.element(picker), time);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
    }

    await choose(null);
    await choose(const TimeOfDay(hour: 12, minute: 0));
    expect(find.text(localization.t('morning_range')), findsOneWidget);
    expect(morning.time, '08:15 AM');
    expect(plans, isEmpty);
    await choose(const TimeOfDay(hour: 5, minute: 35));
    expect(plans.single['days'][key(1)]['Morning']['minute'], 335);
    expect(plans.single['defaults']['Morning']['minute'], 495);
    expect(find.text('05:35 AM'), findsOneWidget);
    expect(morning.time, '05:35 AM');
    expect(morning.durationMinutes, 4);
    expect(morning.isCompleted, isFalse);
    expect(HivService.peekSchedulesForDate(key(1)), tomorrow);
    expect(tomorrow.last.time, '09:00 PM');
    expect(HivService.peekSchedulesForDate(key(2)).first.time, '08:15 AM');
    expect(today.first.time, '07:00 AM');
    expect(today.last.isCompleted, isTrue);
    final at = DateTime(now.year, now.month, now.day + 1, 5, 35);
    expect(BrushReminder.from(morning)!.alertsAfter(now).map((a) => a.at), [
      at.subtract(const Duration(hours: 1)),
      at.subtract(const Duration(minutes: 30)),
      at,
    ]);
  });

  test('female calendar and navigation end in the dashboard rose', () {
    const look = ProfileLook.blossom;
    expect(look.calendarGradient().colors.last, look.dashboard.colors.last);
    expect(look.calendarBase, look.dashboard.colors.last);
    expect(ProfileLook.ocean.calendarBase, kMainBackgroundBlueDark);
  });

  testWidgets(
    'calendar updates its palette without replacing the selected day or timers',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      await Hive.box(
        'settingsBox',
      ).put('appStartDate', yesterday.toIso8601String());
      HivService.getSchedulesForDate(
        yesterday.toIso8601String().split('T').first,
      );
      Future<void> profile(String gender) async {
        await HivService.saveUser(
          UserModel(name: 'Sam', lastName: 'Silva', age: 18, gender: gender),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 550));
      }

      await tester.pumpWidget(const MaterialApp(home: CalenderScreen()));
      await tester.pump(const Duration(seconds: 1));
      final cards = find.byType(BrushingTimerCard);
      final timer = tester.state(cards.first);
      Color? menuColor() =>
          tester.widget<Icon>(find.byIcon(Icons.menu_rounded)).color;
      expect(menuColor(), kMainBackgroundBlueDark);
      await profile('Female');
      expect(menuColor(), ProfileLook.blossom.primary);
      expect(tester.state(cards.first), same(timer));
      expect(tester.widgetList<BrushingTimerCard>(cards).map((c) => c.look), [
        ProfileLook.blossom,
        ProfileLook.blossom,
      ]);
      await tester.tap(find.byIcon(Icons.add).first);
      await tester.pumpAndSettle();
      final sheet = find.byType(AddCustomScheduleSheet);
      expect(
        tester.widget<AddCustomScheduleSheet>(sheet).look,
        ProfileLook.blossom,
      );
      Navigator.pop(tester.element(sheet));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${yesterday.day}').first);
      await tester.pumpAndSettle();
      expect(
        tester.widget<BrushingTimerCard>(cards.first).forcePastDay,
        isTrue,
      );
      await profile('Male');
      expect(menuColor(), kMainBackgroundBlueDark);
      final past = tester.widget<BrushingTimerCard>(cards.first);
      expect(past.forcePastDay, isTrue);
      expect(past.look, ProfileLook.ocean);
    },
  );

  testWidgets('female morning timer stays blue after completion', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    for (final done in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrushingTimerCard(
              key: ValueKey(done),
              look: ProfileLook.blossom,
              schedule: ScheduleModel(
                title: 'Morning',
                time: '07:00 AM',
                durationMinutes: 2,
                isEnabled: true,
                dateKey: DateTime.now().toIso8601String().split('T').first,
                isCompleted: done,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final containers = find.descendant(
        of: find.byType(BrushingTimerCard),
        matching: find.byType(Container),
      );
      final fill =
          tester.widget<Container>(containers.first).decoration
              as BoxDecoration;
      expect(fill.gradient, isNull);
      expect(
        fill.color,
        done ? const Color(0xFF42AFE6) : const Color(0xFF4DC8F5),
      );
    }
  });

  testWidgets('calendar fits below the status bar during keyboard changes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 835);
    tester.view.viewPadding = const FakeViewPadding(top: 40, bottom: 24);
    tester.view.padding = const FakeViewPadding(top: 40, bottom: 24);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: CalenderScreen()));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    final card = find.byType(BrushingTimerCard).first;
    final originalState = tester.state(card);
    expect(
      tester.getTopLeft(find.byIcon(Icons.menu_rounded)).dy,
      greaterThanOrEqualTo(40),
    );

    for (final bottom in [160.0, 340.0, 425.0, 0.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: bottom);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(tester.state(card), same(originalState));
    }
    expect(find.byType(BrushingTimerCard), findsNWidgets(2));
  });

  testWidgets('calendar keeps large text and wrapped controls in bounds', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.view.padding = const FakeViewPadding(top: 38);
    addTearDown(tester.view.reset);
    await Hive.box<ScheduleModel>('scheduleBox').add(
      ScheduleModel(
        title: 'Toothbrush after lunch at school',
        time: '11:45 PM',
        durationMinutes: 2,
        isEnabled: true,
        dateKey: DateTime.now().toIso8601String().split('T').first,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.4)),
              child: child!,
            ),
        home: const CalenderScreen(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Delete'));
    await tester.pump();
    expect(find.text('Delete').hitTestable(), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 264);
    await tester.pump();
    expect(tester.takeException(), isNull);
    tester.view.viewInsets = FakeViewPadding.zero;
    tester.view.physicalSize = const Size(740, 360);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
