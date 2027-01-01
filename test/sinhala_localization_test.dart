import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/l10n/translations.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/screens/ai_agent/tooth_chat_screen.dart';
import 'package:smiley_toothy/screens/brush_history_screen/brush_history_screen.dart';
import 'package:smiley_toothy/screens/calender_screen/calender_screen.dart';
import 'package:smiley_toothy/screens/catch_up_screen/onboarding_guide_screen.dart';
import 'package:smiley_toothy/screens/games/tooth_brushing_game.dart';
import 'package:smiley_toothy/screens/games/tooth_flight_game.dart';
import 'package:smiley_toothy/screens/help_support/help_support_screen.dart';
import 'package:smiley_toothy/screens/home_screen/home_screen.dart';
import 'package:smiley_toothy/screens/register_screen/register_screen.dart';

Widget app(Widget page) => ListenableBuilder(
  listenable: localization,
  builder:
      (_, _) => MaterialApp(
        locale: Locale(localization.currentLanguage),
        supportedLocales: const [Locale('en'), Locale('si'), Locale('ta')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: page,
      ),
);

void main() {
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    Hive.registerAdapter(UserModelAdapter());
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    await Hive.openBox<UserModel>('userBox', bytes: Uint8List(0));
    await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  setUp(() async {
    await Hive.box('settingsBox').put('app_language', 'si');
    localization.init();
  });

  test('every English key has Sinhala text and matching placeholders', () {
    final keys = AppTranslations.keysFor('en');
    expect(AppTranslations.keysFor('si'), unorderedEquals(keys));
    final pattern = RegExp(r'\{\w+\}');
    for (final key in keys) {
      final english = AppTranslations.translate(key, 'en');
      final sinhala = localization.t(key);
      if (!{'app_name', 'english', 'tamil'}.contains(key)) {
        expect(sinhala, matches(RegExp('[අ-ෟ]')), reason: key);
      }
      expect(
        pattern.allMatches(sinhala).map((m) => m[0]),
        unorderedEquals(pattern.allMatches(english).map((m) => m[0])),
        reason: key,
      );
    }
  });

  test('chat understands Sinhala times and keeps the schedule format', () {
    expect(chatBrushTime('රෑ 9:30ට දත් මදින්න මතක් කරන්න'), '9:30 PM');
    expect(chatBrushTime('පෙ.ව. 07:15 දත් මදින්න'), '7:15 AM');
    expect(chatBrushTime('ප.ව. 12.10ට මතක් කරන්න'), '12:10 PM');
    expect(chatBrushTime('schedule a brush at 21:05'), '9:05 PM');
    expect(chatBrushTime('දත් මදින්න 28:73'), isNull);
    expect(chatBrushTime('දත් මදින්නේ කොහොමද?'), isNull);
  });

  test(
    'reminder content follows language without changing saved data',
    () async {
      final slot = ScheduleModel(
        title: 'Night',
        time: '09:15 PM',
        durationMinutes: 2,
        isEnabled: true,
        dateKey: '2030-04-03',
      );
      final alert = BrushReminder.from(slot)!;
      expect(alert.title, contains('රාත්‍රී'));
      expect(alert.body, contains('ප.ව. 09:15'));
      expect(alert.at, DateTime(2030, 4, 3, 21, 15));
      await localization.setLanguage('en');
      expect(alert.body, contains('09:15 PM'));
      expect(slot.title, 'Night');
      expect(slot.time, '09:15 PM');
    },
  );

  testWidgets('first launch can switch to Sinhala and keep it after restart', (
    tester,
  ) async {
    await localization.setLanguage('en');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(const RegisterScreen()));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettleForMenu();
    await tester.tap(find.text('සිංහල'));
    await tester.pumpAndSettleForMenu();
    expect(find.text('පැතිකඩක් සාදන්න'), findsOneWidget);
    expect(Hive.box('settingsBox').get('app_language'), 'si');
    localization.init();
    expect(localization.currentLanguage, 'si');
    expect(tester.takeException(), isNull);
  });

  testWidgets('the guide switches languages mid-tour and supports swiping', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(const OnboardingGuideScreen(firstLaunch: true)),
    );
    await tester.pump();
    expect(find.text('හායි, මම ටූති!'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-270, 0));
    await tester.pumpAndSettleForMenu();
    expect(find.text(localization.t('guide_times')), findsOneWidget);
    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettleForMenu();
    await tester.tap(find.text('தமிழ்'));
    await tester.pumpAndSettleForMenu();
    expect(find.text('நேரத்தைத் தேர்ந்தெடுங்கள்'), findsOneWidget);
    tester.view.physicalSize = const Size(568, 320);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('guide-back')));
    await tester.pumpAndSettleForMenu();
    expect(find.text(localization.t('guide_hi')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final (screen, key) in <(Widget, String)>[
    (const CalenderScreen(), 'Schedule for today'),
    (const BrushHistoryScreen(), 'brush_history'),
    (const HelpSupportScreen(), 'help_support'),
    (const OnboardingGuideScreen(), 'intro'),
    (const ToothBrushingGame(), 'game_drag'),
    (const ToothFlightGame(), 'game_clean'),
    (const HomeScreen(), 'shine'),
  ]) {
    testWidgets('Sinhala $key on a compact phone', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(screen));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.text(localization.t(key)), findsWidgets);
      final context = tester.element(find.byWidget(screen));
      expect(Localizations.localeOf(context).languageCode, 'si');
      expect(
        MaterialLocalizations.of(context).cancelButtonLabel,
        isNot('Cancel'),
      );
      expect(localization.date(DateTime(2026, 1, 2), 'MMMM'), 'ජනවාරි');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}

extension on WidgetTester {
  Future<void> pumpAndSettleForMenu() async {
    await pump();
    await pump(const Duration(milliseconds: 600));
    await pump();
  }
}
