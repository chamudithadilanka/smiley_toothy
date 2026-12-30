import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/models/dental_health_model.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/screens/catch_up_screen/onboarding_guide_screen.dart';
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
  setUp(() async {
    await HivService.logout();
    await Hive.box('settingsBox').clear();
    await HivService.scheduleBox.clear();
    localization.init();
  });

  Future<void> advance(WidgetTester tester, [String key = 'guide-next']) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  testWidgets('first launch shows the interactive guide before registration', (
    tester,
  ) async {
    await openSplash(tester);
    final tooth = find.byType(Image);
    final start = tester.getCenter(tooth);
    await tester.pump(const Duration(milliseconds: 800));
    expect(tester.getCenter(tooth).dy, lessThan(start.dy));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(OnboardingGuideScreen), findsOneWidget);
    expect(HivService.hasSeenGuide, isFalse);
    await advance(tester, 'guide-tooth-0');
    expect(find.text(localization.t('guide_hello')), findsOneWidget);
    expect(find.text(localization.t('guide_try')), findsOneWidget);
    await advance(tester);
    expect(find.text(localization.t('guide_times')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text(localization.t('guide_hello')), findsOneWidget);
    for (final key in [
      'guide_times',
      'guide_timer',
      'guide_wash',
      'guide_rewards',
    ]) {
      await advance(tester);
      expect(find.text(localization.t(key)), findsOneWidget);
      if (key == 'guide_timer') {
        await advance(tester, 'guide-tooth-2');
        expect(find.text('03:00'), findsOneWidget);
      } else if (key == 'guide_wash') {
        await advance(tester, 'guide-tooth-3');
        await tester.pump(const Duration(seconds: 2));
      }
    }
    expect(HivService.hasSeenGuide, isFalse);
    await advance(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect(HivService.hasSeenGuide, isTrue);
    expect(HivService.isRegistered(), isFalse);
    expect(HivService.scheduleBox.isEmpty, isTrue);
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byType(SplashScreen, skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skip goes to registration and stays skipped after restart', (
    tester,
  ) async {
    await openSplash(tester, reduced: true);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump();
    await advance(tester, 'guide-skip');
    expect(find.byType(RegisterScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await openSplash(tester, reduced: true);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump();
    expect(find.byType(OnboardingGuideScreen), findsNothing);
    expect(find.byType(RegisterScreen), findsOneWidget);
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
