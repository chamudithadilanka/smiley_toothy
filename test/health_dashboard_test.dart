import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/dental_health_model.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/screens/health_dashboard/dentist_reminders_screen.dart';
import 'package:smiley_toothy/screens/health_dashboard/health_dashboard_screen.dart';
import 'package:smiley_toothy/screens/health_dashboard/personalized_plans_screen.dart';
import 'package:smiley_toothy/screens/health_dashboard/progress_reports_screen.dart';
import 'package:smiley_toothy/screens/health_dashboard/teeth_scanner_screen.dart';
import 'package:smiley_toothy/service/dental_health_service.dart';
import 'package:smiley_toothy/service/dentist_appointments.dart';
import 'package:smiley_toothy/service/hive_service.dart';

class _Picker extends ImagePicker {
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async => XFile('assets/image/happy.png');
}

void main() {
  late Box settings, visits;
  late Box<DentalHealthRecord> records;
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    Hive.registerAdapter(DentalHealthRecordAdapter());
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    records = await Hive.openBox<DentalHealthRecord>(
      'dentalHealthBox',
      bytes: Uint8List(0),
    );
    settings = await Hive.openBox('settingsBox', bytes: Uint8List(0));
    visits = await Hive.openBox('dentistRemindersBox', bytes: Uint8List(0));
  });
  setUp(() async {
    await HivService.scheduleBox.clear();
    await settings.clear();
    await records.clear();
    await visits.clear();
    localization.init();
  });
  tearDownAll(Hive.close);
  Future<void> session(String day) => DentalHealthService.recordBrushing(
    isMorning: true,
    durationSeconds: 110,
    dateKey: day,
  );

  test(
    'read-only reports count catch-ups and guided sessions once across years',
    () async {
      final end = DateTime(2026, 1, 1);
      expect(DentalHealthService.report(now: end).sessions, 0);
      expect(records, isEmpty);
      expect(HivService.scheduleBox, isEmpty);
      await DentalHealthService.setFloss(end, true);
      await session('2026-01-01');
      await session('2026-01-01');
      await session('2025-12-31');
      await session('2025-12-25');
      await session('2025-11-30');
      for (final name in ['Morning', 'Night', 'Other']) {
        await HivService.scheduleBox.add(
          ScheduleModel(
            title: name,
            time: '07:00 AM',
            durationMinutes: 2,
            isEnabled: true,
            dateKey: '2026-01-01',
            isCompleted: true,
          ),
        );
      }
      final week = DentalHealthService.report(now: end);
      expect(week.sessions, 3);
      expect(week.seconds, 220);
      expect(week.bestRun, 2);
      expect(week.flossDays, 1);
      expect(week.days.last.completed(CarePlan.advanced), 3);
      expect(DentalHealthService.report(now: end, days: 30).sessions, 4);
      expect(DentalHealthService.report(now: end, days: 90).sessions, 5);
    },
  );

  final future = DateTime.now().add(const Duration(days: 4));
  test(
    'visits preserve existing appointments and cancel old alerts on changes',
    () async {
      final calls = <String>[];
      final store = DentistAppointments(
        schedule: (v) async {
          calls.add('set ${v.alertId}');
          return true;
        },
        cancel: (id) async {
          calls.add('cancel $id');
        },
      );
      await visits.put('reminders', [
        {
          'id': '1',
          'date': future.toIso8601String(),
          'title': 'Regular Checkup',
          'notes': 'Routine dental examination',
          'completed': false,
        },
        {
          'id': '2',
          'date': future.toIso8601String(),
          'title': 'Original',
          'completed': false,
        },
      ]);
      expect((await store.load()).single.title, 'Original');
      final visit = DentistVisit(
        id: '1234',
        title: 'Clinic',
        date: future.subtract(const Duration(days: 1)),
        minutesBefore: 60,
      );
      expect(visit.alertAt, visit.date.subtract(const Duration(hours: 1)));
      expect(await store.save(visit), true);
      expect((await store.load()).first.scheduled, true);
      await store.save(visit);
      await store.save(visit.update(completed: true));
      await store.save(visit);
      await store.delete((await store.load()).first);
      expect((await store.load()).single.title, 'Original');
      expect(calls, [
        for (var i = 0; i < 3; i++) ...[
          'set ${visit.alertId}',
          'cancel ${visit.alertId}',
        ],
      ]);
    },
  );

  test('permission denial keeps the visit without claiming an alert', () async {
    final store = DentistAppointments(schedule: (v) async => false);
    expect(
      await store.save(
        DentistVisit(id: 'a', title: 'Test', date: future, minutesBefore: 0),
      ),
      false,
    );
    expect((await store.load()).single.scheduled, false);
  });

  Future<void> open(
    WidgetTester tester,
    Widget page, {
    bool compact = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize =
        compact ? const Size(320, 568) : const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: compact,
                textScaler: TextScaler.linear(compact ? 1.4 : 1),
              ),
              child: child!,
            ),
        home: page,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
  }

  testWidgets(
    'choosing a plan persists and updates the dashboard after returning',
    (tester) async {
      await open(tester, const HealthDashboardScreen());
      expect(find.text('0%'), findsOneWidget);
      await tap(tester, find.text('Personalized Plans'));
      await tap(tester, find.text('Premium Care'));
      await tap(tester, find.text('Flossing'));
      expect(DentalHealthService.plan, CarePlan.premium);
      expect(DentalHealthService.report().flossDays, 1);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('25%'), findsOneWidget);
      await session(AppUtils.dateKey(DateTime.now()));
      await tester.pump();
      expect(find.text('50%'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'all three report tabs use their own range and open the day log',
    (tester) async {
      final now = DateTime.now();
      for (final age in [1, 12, 50]) {
        await session(
          AppUtils.dateKey(DateTime(now.year, now.month, now.day - age)),
        );
      }
      await open(tester, const ProgressReportsScreen());
      expect(find.textContaining('1:50'), findsOneWidget);
      await tap(tester, find.text('30 days'));
      expect(find.textContaining('3:40'), findsOneWidget);
      await tap(tester, find.text('90 days'));
      expect(find.textContaining('5:30'), findsOneWidget);
      await tap(tester, find.text('${now.day}/${now.month}'));
      expect(find.text('Not recorded'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('appointment form validates, saves, completes and deletes', (
    tester,
  ) async {
    final store = DentistAppointments(
      schedule: (_) async => true,
      cancel: (_) async {},
    );
    await open(tester, DentistRemindersScreen(store: store));
    await tap(tester, find.text('Add Reminder'));
    await tap(tester, find.text('Save'));
    expect(find.text('Enter a name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Clinic');
    await tap(tester, find.text('Save'));
    expect((await store.load()).single.title, 'Clinic');
    await tap(tester, find.byTooltip('Edit appointment'));
    await tester.enterText(find.byType(TextFormField).first, 'Clinic B');
    await tap(tester, find.text('Save'));
    expect((await store.load()).single.title, 'Clinic B');
    await tap(tester, find.text('Done'));
    expect((await store.load()).single.completed, true);
    await tap(tester, find.byTooltip('Delete'));
    await tap(tester, find.text('Delete'));
    expect(await store.load(), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('photo preview reads the picked image and can remove it', (
    tester,
  ) async {
    await open(tester, TeethScannerScreen(picker: _Picker()));
    await tester.runAsync(() async {
      await tester.tap(find.text('Gallery'));
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
        if (find.byType(InteractiveViewer).evaluate().isNotEmpty) break;
      }
    });
    await tester.pump();
    expect(find.textContaining('Image brightness'), findsOneWidget);
    await tap(tester, find.byTooltip('Remove photo'));
    expect(find.byType(InteractiveViewer), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for (final lang in ['en', 'si', 'ta']) {
    testWidgets('health screens fit compact devices with larger $lang text', (
      tester,
    ) async {
      await localization.setLanguage(lang);
      for (final page in const <Widget>[
        HealthDashboardScreen(),
        ProgressReportsScreen(),
        PersonalizedPlansScreen(),
        DentistRemindersScreen(),
        TeethScannerScreen(),
      ]) {
        await open(tester, page, compact: true);
        if (page is DentistRemindersScreen) {
          await tap(tester, find.text(localization.t('add_reminder')));
          await tester.ensureVisible(find.text(localization.t('save')));
          await tester.pump();
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }
}
