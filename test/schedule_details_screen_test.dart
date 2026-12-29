import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/dental_health_model.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/screens/calender_screen/schedule_details_screen.dart';
import 'package:smiley_toothy/screens/calender_screen/brushing_routine.dart';
import 'package:smiley_toothy/screens/calender_screen/widgets/mouth_demo.dart';

ScheduleModel routine({
  String title = 'Morning',
  int minutes = 2,
  int day = 0,
  bool done = false,
}) => ScheduleModel(
  title: title,
  time: '11:59 PM',
  durationMinutes: minutes,
  isEnabled: true,
  dateKey: AppUtils.dateKey(DateTime.now().add(Duration(days: day))),
  isCompleted: done,
);

Future<void> open(
  WidgetTester tester,
  ScheduleModel schedule, {
  VoidCallback? onChanged,
  double scale = 1,
  bool reduced = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduced,
            ),
            child: child!,
          ),
      home: ScheduleDetailsScreen(schedule: schedule, onChanged: onChanged),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 550));
  await tester.pump();
}

Future<void> start(WidgetTester tester) =>
    tap(tester, find.text('Start Brushing'));

void main() {
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    Hive.registerAdapter(DentalHealthRecordAdapter());
    Hive.registerAdapter(DentalHealthProfileAdapter());
    await Hive.openBox('settingsBox', bytes: Uint8List(0));
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    await Hive.openBox<DentalHealthRecord>(
      'dentalHealthBox',
      bytes: Uint8List(0),
    );
    await Hive.openBox<DentalHealthProfile>(
      'dentalHealthProfileBox',
      bytes: Uint8List(0),
    );
  });
  tearDownAll(Hive.close);

  test('routines match the scheduled duration with contiguous steps', () {
    for (final title in ['Morning', 'Night', 'Custom']) {
      for (final minutes in [1, 2, 3, 4, 5, 30]) {
        final steps = brushingRoutine(routine(title: title, minutes: minutes));
        var end = 0;
        for (final step in steps) {
          expect(step.start, end);
          expect(step.seconds, isPositive);
          end = step.end;
        }
        expect(end, minutes * 60);
      }
    }
  });

  test('mouth passes cover each surface and clean teeth in brush order', () {
    final passes = [
      for (var i = 0; i < 16; i++) MouthPass.at(BrushAction.all, (i + .5) / 16),
    ];
    expect(passes.map((p) => p.action).toSet(), {
      BrushAction.left,
      BrushAction.right,
      BrushAction.inside,
      BrushAction.top,
    });
    expect(passes.skip(12).map((p) => (p.lower, p.right)), [
      (false, false),
      (false, true),
      (true, false),
      (true, true),
    ]);
    final midway = MouthPass.at(BrushAction.left, 0.25);
    expect(midway.remaining(0, 7), 0);
    expect(midway.remaining(3, 7), inExclusiveRange(0, 1));
    expect(midway.remaining(4, 7), 1);
    expect(MouthPass.at(BrushAction.inside, .5).lower, isTrue);
    expect(MouthPass.at(BrushAction.top, 1).remaining(3, 4), 0);
  });

  testWidgets('brush contact follows the guide clock, pause and seeking', (
    tester,
  ) async {
    await open(tester, routine());
    await start(tester);
    await tap(tester, find.byTooltip('Mute guide'));
    await tap(tester, find.byTooltip('Next'));
    await tap(tester, find.byTooltip('Next'));
    MouthDemo mouth() => tester.widget<MouthDemo>(find.byType(MouthDemo));
    expect(mouth().action, BrushAction.left);
    expect(find.text('Upper left'), findsOneWidget);
    await tap(tester, find.text('Pause'));
    final position = mouth().progress.value;
    await tester.pump(const Duration(seconds: 15));
    expect(mouth().progress.value, position);
    await tap(tester, find.text('Resume'));
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Lower left'), findsOneWidget);
    await tap(tester, find.byTooltip('Next'));
    expect(find.text('Upper right'), findsOneWidget);
    for (final action in [
      BrushAction.inside,
      BrushAction.top,
      BrushAction.tongue,
    ]) {
      await tap(tester, find.byTooltip('Next'));
      expect(mouth().action, action);
      expect(tester.takeException(), isNull);
    }
    await tap(tester, find.byTooltip('Next'));
    expect(find.byType(MouthDemo), findsNothing);
  });

  testWidgets('starting brushing opens a full-screen step guide', (
    tester,
  ) async {
    await open(tester, routine());
    await start(tester);
    expect(find.text('Step 1 of 8'), findsOneWidget);
    expect(
      find.widgetWithText(AppBar, 'Brush Guide').hitTestable(),
      findsOneWidget,
    );
    expect(find.text('10'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Step 2 of 8'), findsOneWidget);
    expect(find.textContaining('01:50'), findsOneWidget);
  });

  testWidgets('lifecycle and manual pause preserve the same countdown', (
    tester,
  ) async {
    await open(tester, routine());
    await start(tester);
    for (final manual in [false, true]) {
      if (manual) await tap(tester, find.text('Pause'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('10'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('10'), findsOneWidget);
    }
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('10'), findsOneWidget);
    await tap(tester, find.text('Resume'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('10'), findsNothing);
  });

  testWidgets('system back suspends the timer and early exit allows restart', (
    tester,
  ) async {
    final schedule = routine();
    await open(tester, schedule);
    await start(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 15));
    expect(find.text('Exit Brushing?'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    await tap(tester, find.text('Exit'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(schedule.isCompleted, isFalse);
    await start(tester);
    expect(find.text('Step 1 of 8'), findsOneWidget);
  });

  testWidgets('step jumps recalculate remaining time and respect pause', (
    tester,
  ) async {
    await open(tester, routine());
    await start(tester);
    await tap(tester, find.text('Pause'));
    await tap(tester, find.byTooltip('Next'));
    expect(find.textContaining('01:50'), findsOneWidget);
    await tap(tester, find.byTooltip('Back').last);
    expect(find.textContaining('02:00'), findsOneWidget);
    await tap(tester, find.text('All steps'));
    await tap(tester, find.text('Brush inner surfaces'));
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Step 5 of 8'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
    expect(find.textContaining('01:00'), findsOneWidget);
  });

  testWidgets('completion is saved once and cannot restart', (tester) async {
    final schedule = routine();
    final schedules = Hive.box<ScheduleModel>('scheduleBox');
    await schedules.put('morning', schedule);
    var changes = 0;
    await open(tester, schedule, onChanged: () => changes++);
    await start(tester);
    await tester.pump(const Duration(seconds: 120));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 550));
    expect(find.byKey(const ValueKey('room-brush')), findsOneWidget);
    expect(schedule.isCompleted, isTrue);
    expect(schedules.get('morning')!.isCompleted, isTrue);
    expect(
      Hive.box<DentalHealthRecord>(
        'dentalHealthBox',
      ).values.single.brushingDuration,
      120,
    );
    await tap(tester, find.byKey(const ValueKey('room-back')));
    expect(find.text('Brushing Completed!'), findsOneWidget);
    expect(find.text('Start Brushing'), findsNothing);
    expect(changes, 1);
  });

  testWidgets('step details and guide use the selected language', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);
    addTearDown(() => localization.setLanguage('en'));
    for (final language in ['si', 'ta']) {
      localization.setLanguage(language);
      await open(tester, routine(), scale: 1.2);
      final rinse = localization.t('step_rinse');
      final tip = localization.t('tip_rinse');
      await tap(tester, find.text(rinse));
      expect(find.text(tip), findsOneWidget);
      await tap(tester, find.text(localization.t('start_brushing')));
      expect(find.text(tip), findsOneWidget);
      await tap(tester, find.byTooltip(localization.t('mute_guide')));
      await tap(tester, find.byTooltip(localization.t('next')));
      await tap(tester, find.byTooltip(localization.t('next')));
      expect(find.text(localization.t('guide_upper_left')), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(find.text(localization.t('guide_lower_left')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('past and future dates do not start a session for today', (
    tester,
  ) async {
    await open(tester, routine(day: -1));
    expect(find.text('Missed'), findsOneWidget);
    expect(find.text('Start Brushing'), findsNothing);
    await open(tester, routine(day: 1));
    expect(find.text('Missed'), findsNothing);
    expect(find.text('Reschedule'), findsOneWidget);
  });

  testWidgets(
    'routine headers and guides fit compact screens with larger text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      const stepCounts = {'Morning': 8, 'Night': 9, 'Afternoon': 3};
      for (final title in stepCounts.keys) {
        await open(
          tester,
          routine(title: title, minutes: 3),
          scale: 1.4,
          reduced: true,
        );
        expect(find.text('03:00'), findsOneWidget);
        await start(tester);
        expect(find.text('Step 1 of ${stepCounts[title]}'), findsOneWidget);
        await tap(tester, find.byTooltip('Mute guide'));
        await tap(tester, find.byTooltip('Next'));
        if (title == 'Morning') await tap(tester, find.byTooltip('Next'));
        expect(find.byType(MouthDemo), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );
}
