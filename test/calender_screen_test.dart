import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/screens/calender_screen/calender_screen.dart';
import 'package:smiley_toothy/screens/calender_screen/widgets/schedule_card.dart';

void main() {
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  setUp(() async {
    await Hive.box<ScheduleModel>('scheduleBox').clear();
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
