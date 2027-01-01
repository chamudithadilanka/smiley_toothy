import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/dental_health_model.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/screens/brush_history_screen/brush_history_screen.dart';
import 'package:smiley_toothy/screens/help_support/help_support_screen.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_screen_sidebar.dart';
import 'package:smiley_toothy/screens/settings_screen/settings_screen.dart';
import 'package:smiley_toothy/screens/tooth_care/care_sound.dart';
import 'package:smiley_toothy/service/brush_history.dart';
import 'package:smiley_toothy/service/hive_service.dart';

ScheduleModel slot(
  String key,
  String name, {
  bool done = false,
  bool enabled = true,
}) => ScheduleModel(
  title: name,
  time: name == 'Night' ? '09:00 PM' : '07:00 AM',
  durationMinutes: 2,
  isEnabled: enabled,
  isCompleted: done,
  dateKey: key,
);

Widget app(Widget child, {double scale = 1}) => ListenableBuilder(
  listenable: localization,
  builder:
      (_, _) => MaterialApp(
        locale: Locale(localization.currentLanguage),
        supportedLocales: const [Locale('en'), Locale('si'), Locale('ta')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder:
            (context, page) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: page!,
            ),
        home: child,
      ),
);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

void main() {
  setUpAll(() async {
    Hive.registerAdapter(UserModelAdapter());
    Hive.registerAdapter(ScheduleModelAdapter());
    Hive.registerAdapter(DentalHealthRecordAdapter());
    await Hive.openBox<UserModel>('userBox', bytes: Uint8List(0));
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    await Hive.openBox<DentalHealthRecord>(
      'dentalHealthBox',
      bytes: Uint8List(0),
    );
    await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  Future<void> profile(String id) => HivService.saveUser(
    UserModel(
      playerId: id,
      name: 'Toothy',
      lastName: 'Smile',
      age: 19,
      gender: 'female',
    ),
  );
  setUp(() async {
    await Hive.box('settingsBox').clear();
    await HivService.scheduleBox.clear();
    await Hive.box<DentalHealthRecord>('dentalHealthBox').clear();
    await profile('one');
    localization.init();
  });

  testWidgets(
    'Android data deletion requires confirmation and handles refusal',
    (tester) async {
      const channel = MethodChannel('smiley/privacy');
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return false;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(app(const SettingsScreen()));
      final erase = find.byKey(const ValueKey('erase-local-data'));
      await tap(tester, erase);
      expect(find.text(localization.t('erase_confirm')), findsOneWidget);
      await tap(tester, find.text(localization.t('cancel')));
      expect(calls, isEmpty);
      expect(HivService.isRegistered(), isTrue);
      await tap(tester, erase);
      await tap(tester, find.byKey(const ValueKey('confirm-erase')));
      expect(calls, ['clearLocalData']);
      expect(find.text(localization.t('erase_failed')), findsOneWidget);
      expect(HivService.isRegistered(), isTrue);
    },
  );

  testWidgets('Help copies the support email and opens privacy separately', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    String? copied;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(app(const HelpSupportScreen()));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    await tap(tester, find.text(AppConstants.supportEmail));
    expect(copied, AppConstants.supportEmail);
    expect(find.text(localization.t('email_copied')), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await tap(tester, find.text(localization.t('privacy')));
    expect(find.byType(AlertDialog), findsOneWidget);
    for (final key in ['routine_privacy', 'privacy_details', 'ad_disclosure']) {
      expect(find.text(localization.t(key)), findsOneWidget);
    }
    await tap(tester, find.byType(TextButton));
    expect(find.byType(AlertDialog), findsNothing);
  });

  test('calendar boundaries, duplicates, custom sessions and grace time', () {
    final schedules = [
      slot('2026-12-30', 'Morning', done: true),
      slot('2026-12-31', 'Night', done: true),
      slot('2027-01-01', 'Morning'),
      slot('2027-01-01', 'Night'),
      slot('2027-01-01', 'Disabled', enabled: false),
      slot('2027-01-02', 'Morning', done: true),
    ];
    BrushHistory at(int minute) => BrushHistory.calculate(
      start: DateTime(2026, 12, 30),
      now: DateTime(2027, 1, 1, 7, minute),
      schedules: schedules,
      records: [DentalHealthRecord(dateKey: '2026-12-31', nightBrushed: true)],
    );
    final early = at(9);
    expect(early.day(early.today).status, BrushDayStatus.pending);
    expect(early.due, 2);
    expect(early.completed, 2);
    expect(early.streak, 2);
    expect(early.best, 2);
    expect(at(10).due, 3);
    schedules[2].isCompleted = true;
    expect(at(11).day(early.today).status, BrushDayStatus.partial);
    schedules[3].isCompleted = true;
    expect(at(11).streak, 3);
    schedules.add(slot('2026-12-31', 'Lunch'));
    expect(at(11).streak, 1);
  });

  test('history is read-only and scoped to the current profile', () async {
    final now = DateTime.now();
    final key = AppUtils.dateKey(now);
    await HivService.saveSchedule(slot(key, 'Morning', done: true));
    await Hive.box<DentalHealthRecord>('dentalHealthBox').put(
      HivService.activityKey(key),
      DentalHealthRecord(dateKey: key, nightBrushed: true),
    );
    expect(BrushHistory.read(now).completed, 2);
    await profile('two');
    expect(BrushHistory.read(now).days, isEmpty);
    expect(HivService.scheduleBox.length, 1);
  });

  testWidgets('menu switches tabs, closes on back and opens Settings', (
    tester,
  ) async {
    int tab = 1;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Builder(
            builder:
                (context) => ElevatedButton(
                  onPressed:
                      () => HomeScreenSidebar.open(
                        context,
                        currentTab: 1,
                        selectTab: (i) => tab = i,
                      ),
                  child: const Text('open'),
                ),
          ),
        ),
      ),
    );
    await tap(tester, find.text('open'));
    await tap(tester, find.byKey(const ValueKey('menu-home')));
    expect(tab, 0);
    expect(find.byType(HomeScreenSidebar), findsNothing);
    await tap(tester, find.text('open'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreenSidebar), findsNothing);
    await tap(tester, find.text('open'));
    await tap(tester, find.byKey(const ValueKey('menu-settings')));
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('voice, sound, language and new timer defaults persist', (
    tester,
  ) async {
    final now = DateTime.now();
    final existing = HivService.getSchedulesForDate(AppUtils.dateKey(now));
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    expect(HivService.nextUnscheduledDay(now), tomorrow);
    await tester.pumpWidget(app(const SettingsScreen()));
    await tap(tester, find.byKey(const ValueKey('timer-4')));
    await tap(tester, find.byKey(const ValueKey('guide_voice')));
    await tap(tester, find.byKey(const ValueKey('care_sounds')));
    expect(HivService.guideMuted, isTrue);
    expect(CareSound.muted, isTrue);
    expect(existing.first.durationMinutes, 2);
    expect(
      HivService.getSchedulesForDate(
        AppUtils.dateKey(tomorrow),
      ).map((s) => s.durationMinutes),
      [4, 4],
    );
    await tap(tester, find.byKey(const ValueKey('settings-language')));
    await tap(tester, find.byKey(const ValueKey('language-si')));
    localization.init();
    expect(localization.currentLanguage, 'si');
    expect(find.text(localization.t('settings')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await profile('two');
    expect(HivService.defaultBrushMinutes, isNull);
    expect(HivService.guideMuted, isFalse);
    expect(CareSound.muted, isFalse);
  });

  testWidgets(
    'language sheet keeps selection on close and saves a new language',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 480);
      addTearDown(tester.view.reset);
      await localization.setLanguage('ta');
      await tester.pumpWidget(app(const SettingsScreen(), scale: 1.5));
      final open = find.byKey(const ValueKey('settings-language'));
      await tap(tester, open);
      expect(find.text(localization.t('select_language')), findsOneWidget);
      final tamil = find.byKey(const ValueKey('language-ta'));
      expect(tester.widget<Semantics>(tamil).properties.selected, isTrue);
      expect(
        find.descendant(
          of: tamil,
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );
      await tap(tester, find.byType(CloseButton));
      expect(localization.currentLanguage, 'ta');
      expect(find.byType(SettingsScreen), findsOneWidget);
      await tap(tester, open);
      await tap(tester, find.byKey(const ValueKey('language-en')));
      localization.init();
      expect(localization.currentLanguage, 'en');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('previous month, today and live completion refresh', (
    tester,
  ) async {
    final today = DateTime.now();
    final previous = DateTime(today.year, today.month, 0);
    await HivService.saveSchedule(
      slot(AppUtils.dateKey(previous), 'Lunch', done: true),
    );
    final current = slot(AppUtils.dateKey(today), 'Morning');
    await HivService.saveSchedule(current);
    await tester.pumpWidget(app(const BrushHistoryScreen()));
    await tap(tester, find.byIcon(Icons.chevron_left_rounded));
    expect(find.text('Lunch'), findsOneWidget);
    await tap(tester, find.text(localization.t('today_label')));
    expect(find.text('Morning'), findsOneWidget);
    current.isCompleted = true;
    await current.save();
    await tester.pump();
    expect(find.text(localization.t('done')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final code in ['en', 'si', 'ta']) {
    testWidgets('small phone with larger $code text', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      await localization.setLanguage(code);
      HivService.getSchedulesForDate(AppUtils.dateKey(DateTime.now()));
      for (final screen in [
        const SettingsScreen(),
        const HelpSupportScreen(),
        const BrushHistoryScreen(),
        const HomeScreenSidebar(currentTab: 0),
      ]) {
        await tester.pumpWidget(app(screen, scale: 1.4));
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }
}
