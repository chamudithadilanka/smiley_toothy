import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smiley_toothy/ads/family_banner.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/screens/daily_strike_screen/daily_strike_screen.dart';
import 'package:smiley_toothy/screens/games/tooth_brushing_game.dart';
import 'package:smiley_toothy/screens/games/tooth_flight_game.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/daily_strike_widget.dart';
import 'package:smiley_toothy/service/daily_checkin_service.dart';

void main() {
  late Box settings;
  setUpAll(() async {
    settings = await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  setUp(() async {
    await settings.clear();
    localization.init();
  });
  tearDownAll(Hive.close);

  Future<int> visit(DateTime at) =>
      DailyCheckInService.performDailyCheckIn(now: at);

  test(
    'midnight counts once across a year boundary, even just minutes apart',
    () async {
      final late = DateTime(2025, 12, 31, 23, 59);
      final early = DateTime(2026, 1, 1, 0, 1);
      expect(await visit(late), 10);
      expect(await Future.wait([visit(early), visit(early)]), [10, 0]);
      expect(await visit(DateTime(2026, 1, 1, 23)), 0);
      expect(await visit(late), 0);
      final data = DailyCheckInService.read(now: early);
      expect(data.count, 2);
      expect(data.points, 20);
      expect(data.recentDays, {
        DateTime.utc(2025, 12, 31),
        DateTime.utc(2026, 1, 1),
      });
    },
  );

  test(
    'missing a calendar date breaks the streak even before 48 hours',
    () async {
      await visit(DateTime(2024, 2, 27, 23));
      await visit(DateTime(2024, 2, 28, 23));
      final march = DateTime(2024, 3, 1, 1);
      expect(DailyCheckInService.getStrikeCount(now: march), 0);
      expect(await visit(march), 10);
      final data = DailyCheckInService.read(now: march);
      expect(data.count, 1);
      expect(data.points, 30);
      expect(data.recentDays, {
        DateTime.utc(2024, 2, 27),
        DateTime.utc(2024, 2, 28),
        DateTime.utc(2024, 3, 1),
      });
      await DailyCheckInService.resetStreak();
      expect(DailyCheckInService.read(now: march).recentDays, isEmpty);
      expect(DailyCheckInService.getTotalRewards(), 30);
    },
  );

  test(
    'legacy timestamps migrate without a second credit or a fabricated bonus',
    () async {
      await settings.putAll({
        'lastCheckInDate': '2026-01-30T23:59:00.000',
        'strikeCount': 29,
        'totalRewards': 500,
      });
      expect(await visit(DateTime(2026, 1, 30, 23, 59)), 0);
      final day30 = DateTime(2026, 1, 31);
      expect(await visit(day30), 200);
      final data = DailyCheckInService.read(now: day30);
      expect(data.count, 30);
      expect(data.points, 700);
      expect(data.todayReward, 200);
      expect(data.recentDays.length, 7);
      expect(await visit(DateTime(2026, 2, 1)), 10);
      expect(
        DailyCheckInService.read(now: DateTime(2026, 2, 1)).recentDays.length,
        7,
      );
    },
  );

  test(
    'rewards repeat and only the highest applies on overlapping days',
    () async {
      for (var day = 1; day <= 60; day++) {
        final reward = await visit(DateTime(2026, 1, day));
        expect(
          reward,
          day % 30 == 0
              ? 200
              : day % 7 == 0
              ? 50
              : day % 3 == 0
              ? 20
              : 10,
          reason: 'day $day',
        );
      }
    },
  );

  Future<void> open(
    WidgetTester tester,
    Widget widget, {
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
                textScaler: TextScaler.linear(compact ? 1.5 : 1),
              ),
              child: child!,
            ),
        home: widget,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
  }

  Future<void> previous(int count) async {
    final now = DateTime.now();
    await settings.putAll({
      'lastCheckInDate':
          DateTime(now.year, now.month, now.day - 1, 23, 59).toIso8601String(),
      'strikeCount': count,
      'totalRewards': 80,
    });
  }

  testWidgets(
    'card shows the new reward then total and opens the same streak once',
    (tester) async {
      await previous(6);
      await open(
        tester,
        const Scaffold(body: Center(child: DailyStrikeWidget())),
      );
      expect(find.text('+50'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('130'), findsOneWidget);
      expect(find.text('+50'), findsNothing);
      await tester.tap(find.byType(DailyStrikeWidget));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('7'), findsOneWidget);
      expect(find.text('130 pts'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsNWidgets(7));
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ToothBrushingGame), findsOneWidget);
      expect(DailyCheckInService.getTotalRewards(), 130);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('day 30 awards 200 points and both games are playable', (
    tester,
  ) async {
    await previous(29);
    await open(tester, const DailyStrikeScreen());
    expect(
      tester.widget<FamilyBanner>(find.byType(FamilyBanner)).placement,
      AdPlacement.streak,
    );
    expect(find.text('280 pts'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsNWidgets(2));
    final button = find.byIcon(Icons.play_arrow_rounded).last;
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ToothFlightGame), findsOneWidget);
    expect(find.byType(FamilyBanner), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('resume refreshes yesterday once without replaying a reward', (
    tester,
  ) async {
    await previous(2);
    await open(tester, const DailyStrikeScreen(), compact: true);
    expect(DailyCheckInService.getTotalRewards(), 100);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await settings.clear();
    await previous(6);
    await tester.pump();
    expect(DailyCheckInService.getTotalRewards(), 80);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(find.text('130 pts'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(DailyCheckInService.getTotalRewards(), 130);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'opening on another tab credits the date without a reward popup',
    (tester) async {
      await previous(6);
      await open(
        tester,
        const Scaffold(
          body: TickerMode(
            enabled: false,
            child: Center(child: DailyStrikeWidget()),
          ),
        ),
      );
      expect(DailyCheckInService.getStrikeCount(), 7);
      expect(find.text('130'), findsOneWidget);
      expect(find.text('+50'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final language in ['en', 'si', 'ta']) {
    testWidgets(
      'compact $language layout with large text and motion disabled',
      (tester) async {
        await localization.setLanguage(language);
        await open(tester, const DailyStrikeScreen(), compact: true);
        expect(find.byIcon(Icons.lock_outline_rounded), findsNWidgets(3));
        expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(localization.t('daily_strike')),
          ),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text(localization.t('streak_hint')));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
