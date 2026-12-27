import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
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
