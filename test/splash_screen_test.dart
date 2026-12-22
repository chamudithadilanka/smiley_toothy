import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/models/dental_health_model.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/main_screen.dart';
import 'package:smiley_toothy/screens/register_screen/register_screen.dart';
import 'package:smiley_toothy/screens/splash_screen/dart/splash_screen.dart';
import 'package:smiley_toothy/service/hive_service.dart';

Future<void> openSplash(WidgetTester tester, {bool reduced = false}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
      home: const SplashScreen(),
    ),
  );
}

void main() {
  setUpAll(() async {
    Hive.registerAdapter(UserModelAdapter());
    Hive.registerAdapter(ScheduleModelAdapter());
    Hive.registerAdapter(DentalHealthRecordAdapter());
    Hive.registerAdapter(DentalHealthProfileAdapter());
    await Hive.openBox<UserModel>('userBox', bytes: Uint8List(0));
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    await Hive.openBox<DentalHealthRecord>(
      'dentalHealthBox',
      bytes: Uint8List(0),
    );
    await Hive.openBox<DentalHealthProfile>(
      'dentalHealthProfileBox',
      bytes: Uint8List(0),
    );
    await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  setUp(HivService.logout);

  testWidgets('tooth rises then the splash is replaced by registration', (
    tester,
  ) async {
    await openSplash(tester);
    final tooth = find.byType(Image);
    final start = tester.getCenter(tooth);
    await tester.pump(const Duration(milliseconds: 800));
    expect(tester.getCenter(tooth).dy, lessThan(start.dy));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 4),
    );
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byType(SplashScreen, skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'reduced motion keeps the tooth still and opens the saved profile home',
    (tester) async {
      await HivService.saveUser(
        UserModel(name: 'Amal', lastName: 'Fernando', age: 26, gender: 'Male'),
      );
      await openSplash(tester, reduced: true);
      final tooth = find.byType(Image);
      final initial = tester.getCenter(tooth);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getCenter(tooth), initial);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      await tester.pump();
      expect(find.byType(MainScreenWithNavBar), findsOneWidget);
      expect(find.byType(SplashScreen, skipOffstage: false), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('splash resizes and can be removed before navigation', (
    tester,
  ) async {
    await openSplash(tester);
    for (final size in [const Size(320, 568), const Size(568, 320)]) {
      tester.view.physicalSize = size;
      await tester.pump(const Duration(milliseconds: 750));
      expect(find.bySemanticsLabel('Smiley Toothy'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });
}
