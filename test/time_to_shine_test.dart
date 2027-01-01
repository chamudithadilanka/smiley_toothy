import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_container_box_left.dart';

void main() {
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  setUp(() => HivService.scheduleBox.clear());

  testWidgets('countdown follows tomorrow’s saved morning time', (t) async {
    final now = DateTime.now();
    final today = HivService.getSchedulesForDate(AppUtils.dateKey(now));
    for (final slot in today) {
      slot.isCompleted = true;
      await slot.save();
    }
    final target = DateTime(now.year, now.month, now.day + 1, 9, 25);
    final next = HivService.getSchedulesForDate(AppUtils.dateKey(target)).first;
    next.time = '09:25 AM';
    await next.save();
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: HomeScreenContainerBoxLeft())),
    );
    final remaining = target.difference(DateTime.now());
    expect(
      find.text(
        '${remaining.inHours}h ${remaining.inMinutes.remainder(60).toString().padLeft(2, '0')}m',
      ),
      findsOneWidget,
    );
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('only the small tooth moves and reduced motion stops it', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    var taps = 0;
    Widget card({bool reduced = false}) => MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 844),
            disableAnimations: reduced,
          ),
          child: Center(
            child: HomeScreenContainerBoxLeft(onToothTap: () => taps++),
          ),
        ),
      ),
    );

    await tester.pumpWidget(card());
    final tooth = find.byType(Image);
    final box = find.byType(HomeScreenContainerBoxLeft);
    final initial = tester.getCenter(tooth);
    final bounds = tester.getRect(box);
    await tester.pump(const Duration(milliseconds: 850));
    expect(tester.getCenter(tooth).dy, lessThan(initial.dy));
    await tester.tap(tooth);
    expect(taps, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.getCenter(tooth).dy, lessThan(initial.dy - 4));
    expect(tester.getRect(box), bounds);

    await tester.pumpWidget(card(reduced: true));
    await tester.pump(const Duration(milliseconds: 850));
    expect(tester.getCenter(tooth), initial);
    expect(tester.takeException(), isNull);
  });
}
