import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smiley_toothy/ads/family_banner.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/screens/calender_screen/schedule_details_screen.dart';
import 'package:smiley_toothy/screens/calender_screen/widgets/schedule_card.dart';
import 'package:smiley_toothy/screens/catch_up_screen/catch_up_screen.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/animated_tooth.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/breething_tooth.dart';
import 'package:smiley_toothy/screens/tooth_care/care_builder.dart';
import 'package:smiley_toothy/screens/tooth_care/enamel.dart';
import 'package:smiley_toothy/screens/tooth_care/pet_room.dart';
import 'package:smiley_toothy/screens/tooth_care/wash_tools.dart';
import 'package:smiley_toothy/screens/tooth_care/tooth_wash_screen.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/service/tooth_care.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';

void main() {
  late Box settings;
  late Box<ScheduleModel> slots;
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    settings = await Hive.openBox('settingsBox', bytes: Uint8List(0));
    slots = await Hive.openBox<ScheduleModel>(
      'scheduleBox',
      bytes: Uint8List(0),
    );
  });
  tearDownAll(Hive.close);
  setUp(() async {
    await slots.clear();
    await settings.clear();
  });

  test(
    'morning wash stays clean, then plaque builds up to the saved night time',
    () async {
      DateTime hour(int h) => DateTime(2027, 2, 3, h);
      ToothCare at(int h) => ToothCare.today(at: hour(h));
      final pair = HivService.getSchedulesForDate(AppUtils.dateKey(hour(7)));
      final morning = pair.first, night = pair.last;
      night.time = '08:00 PM';
      expect(at(6).mood, ToothStatus.sad);
      expect(at(6).pending, isNull);
      await ToothCare.wash(morning, at: hour(6));
      expect(at(6).plaque, 1);
      morning.isCompleted = true;
      await morning.save();
      expect(at(7).pending, morning);
      expect(at(7).plaque, 1);
      await ToothCare.wash(morning, at: hour(7));
      expect(at(8).plaque, 0);
      expect(at(8).mood, ToothStatus.happy);
      expect(at(8).pending, isNull);
      expect(at(13).plaque, inExclusiveRange(0, at(17).plaque));
      expect(at(17).plaque, lessThan(1));
      expect(at(20).plaque, 1);
      night.isCompleted = true;
      await night.save();
      expect(at(20).pending, night);
      await ToothCare.wash(night, at: hour(20));
      expect(at(23).plaque, 0);
      expect(at(23).pending, isNull);
      expect(at(23).bothDone, true);
      expect(at(30).plaque, 1);
      expect(at(30).pending, isNull);
      expect(slots.length, 2);
    },
  );

  test('only the current saved completion unlocks one rinse', () async {
    DateTime hour(int h) => DateTime(2027, 2, 3, h);
    final pair = HivService.getSchedulesForDate(AppUtils.dateKey(hour(7)));
    final morning = pair.first, night = pair.last;
    final copy = ScheduleModel(
      title: morning.title,
      time: morning.time,
      durationMinutes: morning.durationMinutes,
      isEnabled: true,
      dateKey: morning.dateKey,
      isCompleted: true,
    );
    expect(await ToothCare.wash(copy, at: hour(7)), isFalse);
    expect(await ToothCare.wash(morning, at: hour(7)), isFalse);
    expect(await ToothCare.wash(night, at: hour(7)), isFalse);
    morning.isCompleted = true;
    await morning.save();
    expect(ToothCare.eligible(morning, at: hour(7)), isTrue);
    expect(await ToothCare.wash(morning, at: hour(7)), isTrue);
    final plaque = ToothCare.today(at: hour(16)).plaque;
    expect(plaque, greaterThan(0));
    expect(await ToothCare.wash(morning, at: hour(16)), isFalse);
    expect(ToothCare.today(at: hour(16)).plaque, plaque);
    expect(await ToothCare.wash(night, at: hour(21)), isFalse);
    night.isCompleted = true;
    await night.save();
    expect(ToothCare.eligible(morning, at: hour(21)), isFalse);
    expect(await ToothCare.wash(night, at: hour(21)), isTrue);
    expect(await ToothCare.wash(night, at: hour(22)), isFalse);
  });

  test(
    'a skipped morning game cannot clean the tooth before night brushing',
    () async {
      DateTime hour(int h) => DateTime(2027, 2, 3, h);
      final pair = HivService.getSchedulesForDate(AppUtils.dateKey(hour(7)));
      pair.first.isCompleted = true;
      await pair.first.save();
      expect(ToothCare.today(at: hour(7)).pending, pair.first);
      for (final h in [18, 20, 21, 22]) {
        expect(ToothCare.today(at: hour(h)).pending, isNull);
        expect(await ToothCare.wash(pair.first, at: hour(h)), isFalse);
        expect(ToothCare.today(at: hour(h)).plaque, 1);
      }
      pair.last.isCompleted = true;
      await pair.last.save();
      expect(ToothCare.today(at: hour(22)).pending, pair.last);
      expect(await ToothCare.wash(pair.first, at: hour(22)), isFalse);
    },
  );

  test(
    'bedtime needs a night wash and ends at sunrise or an earlier routine',
    () async {
      DateTime at(int hour) => DateTime(2027, 2, 3, hour);
      final pair = HivService.getSchedulesForDate(AppUtils.dateKey(at(7)));
      final morning = pair.first, night = pair.last;
      morning.isCompleted = true;
      await morning.save();
      await ToothCare.wash(morning, at: at(7));
      expect(ToothCare.today(at: at(8)).friendSlot, morning);
      expect(await ToothCare.setAsleep(morning, true, at: at(8)), isFalse);
      expect(ToothCare.today(at: at(12)).friendSlot, isNull);
      night.isCompleted = true;
      await night.save();
      expect(await ToothCare.setAsleep(night, true, at: at(22)), isFalse);
      await ToothCare.wash(night, at: at(22));
      expect(await ToothCare.setAsleep(night, true, at: at(23)), isTrue);
      expect(ToothCare.today(at: at(25)).asleep, isTrue);
      expect(ToothCare.today(at: at(29)).asleep, isTrue);
      expect(ToothCare.today(at: at(30)).asleep, isFalse);
      expect(ToothCare.today(at: at(30)).plaque, 1);
      final early =
          HivService.getSchedulesForDate(AppUtils.dateKey(at(29))).first;
      early.time = '05:00 AM';
      await early.save();
      expect(ToothCare.today(at: at(29)).asleep, isFalse);
      expect(await ToothCare.setAsleep(night, true, at: at(29)), isFalse);
      expect(await ToothCare.setAsleep(night, false, at: at(28)), isTrue);
      expect(ToothCare.today(at: at(28)).asleep, isFalse);
      expect(ToothCare.today(at: at(28)).friendSlot, isNull);
    },
  );

  test('bristles only clean along their path', () {
    final left = List<double>.filled(spots.length, 1);
    scrub(left, Offset.zero, const Offset(1, 0));
    expect(left, everyElement(1));
    scrub(left, const Offset(.12, .64), const Offset(.51, .64));
    expect(left.first, 0);
    expect(left[1], 1);
  });

  test('a custom session or a late wash cannot clean the next day', () async {
    final night = DateTime(2027, 2, 3, 23, 59);
    final morning = night.add(const Duration(minutes: 2));
    final old = HivService.getSchedulesForDate(AppUtils.dateKey(night)).last;
    old.isCompleted = true;
    await old.save();
    final custom = ScheduleModel(
      title: 'Lunch',
      time: '01:00 PM',
      durationMinutes: 2,
      isEnabled: true,
      isCompleted: true,
      dateKey: AppUtils.dateKey(morning),
    );
    expect(ToothCare.eligible(custom, at: morning), isFalse);
    expect(ToothCare.eligible(old, at: morning), isFalse);
    await ToothCare.wash(old, at: morning);
    final next = HivService.getSchedulesForDate(AppUtils.dateKey(morning)).last;
    next.isCompleted = true;
    await next.save();
    expect(ToothCare.today(at: morning).pending, next);
    expect(ToothCare.today(at: morning).plaque, 1);
  });

  List<ScheduleModel> today() =>
      HivService.getSchedulesForDate(AppUtils.dateKey(DateTime.now()));

  // Isolate the morning-game UI from the actual hour on the test machine.
  // The tests above exercise both schedules across the evening boundary.
  Future<ScheduleModel> morningOnly() async {
    final pair = today();
    pair.last.isEnabled = false;
    await pair.last.save();
    return pair.first;
  }

  Future<void> show(
    WidgetTester t,
    Widget screen, {
    bool reduced = false,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 568);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: child!,
            ),
        home: screen,
      ),
    );
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> tap(WidgetTester t, Finder target) async {
    await t.ensureVisible(target);
    await t.pump();
    await t.tap(target);
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
  }

  testWidgets('night details and the clean wash room offer the same alarm', (
    t,
  ) async {
    final night = today().last;
    night.isCompleted = true;
    await night.save();
    await show(t, ScheduleDetailsScreen(schedule: night));
    expect(find.text(localization.t('plan_morning')), findsOneWidget);
    await ToothCare.wash(night);
    await show(t, ToothWashScreen(slot: night));
    await tap(t, find.byIcon(Icons.alarm_add_rounded));
    expect(find.byType(TimePickerDialog), findsOneWidget);
    expect(find.text(localization.t('plan_morning')), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('home and direct game access stay locked before completion', (
    t,
  ) async {
    final slot = today().last;
    await show(t, const Scaffold(body: Center(child: BreathingTooth())));
    expect(find.text('Brush my tooth'), findsNothing);
    await tap(t, find.byType(AnimatedTooth));
    expect(find.byType(ToothWashScreen), findsNothing);
    await show(t, ToothWashScreen(slot: slot));
    expect(find.byKey(const ValueKey('wash-board')), findsNothing);
    expect(await ToothCare.wash(slot), isFalse);
    expect(ToothCare.today().plaque, 1);
    expect(slot.isCompleted, isFalse);
  });

  testWidgets(
    'completed routine loses its button as soon as the wash is saved',
    (t) async {
      final slot = today().last..isCompleted = true;
      await slot.save();
      await show(t, ScheduleDetailsScreen(schedule: slot));
      expect(find.text('Brush my tooth'), findsOneWidget);
      expect(await ToothCare.wash(slot), isTrue);
      await t.pump();
      expect(find.text('Brush my tooth'), findsNothing);
      await openToothWash(t.element(find.byType(ScheduleDetailsScreen)), slot);
      await t.pump();
      expect(find.byType(ToothWashScreen), findsNothing);
    },
  );

  for (final night in [false, true]) {
    testWidgets(
      'home resumes ${night ? 'night' : 'morning'} and updates only after washing',
      (t) async {
        final slot = night ? today().last : await morningOnly();
        slot.isCompleted = true;
        await slot.save();
        await show(
          t,
          const Scaffold(body: Center(child: BreathingTooth())),
          reduced: night,
        );
        AnimatedTooth buddy() =>
            t.widget<AnimatedTooth>(find.byType(AnimatedTooth));
        expect(buddy().plaque, 1);
        expect(
          t.getTopLeft(find.text('Brush my tooth')).dy,
          greaterThan(t.getBottomLeft(find.byType(AnimatedTooth)).dy),
        );
        await tap(t, find.text('Brush my tooth'));
        final board = find.byKey(const ValueKey('wash-board'));
        expect(board, findsOneWidget);
        await t.tap(board);
        await t.pump();
        expect(find.text('0%'), findsOneWidget);
        await tap(t, find.byIcon(Icons.close_rounded));
        expect(slot.isCompleted, true);
        expect(buddy().plaque, 1);
        await tap(t, find.byType(AnimatedTooth));
        expect(board, findsOneWidget);
        expect(find.byType(PasteCabinet), findsOneWidget);
        await tap(t, find.byKey(const ValueKey('room-play')));
        await tap(t, find.byKey(const ValueKey('room-wash')));
        expect(find.byKey(const ValueKey('wash_title')), findsNothing);
        expect(find.byType(PetRoom), findsOneWidget);
        expect(board, findsOneWidget);
        final rect = t.getRect(board);
        for (final spot in spots) {
          final origin = rect.topLeft + spot * rect.width;
          final gesture = await t.startGesture(
            origin - Offset(.08 * rect.width, 0),
          );
          for (final x in [-.06, .04, .14, .04, -.06, -.14]) {
            await gesture.moveTo(origin + Offset(x * rect.width, 0));
            await t.pump(const Duration(milliseconds: 16));
          }
          await gesture.up();
        }
        expect(find.text('100%'), findsOneWidget);
        expect(ToothCare.today().pending, slot);
        final action = find.byWidgetPredicate(
          (widget) => widget is FilledButton,
        );
        if (night) {
          await t.ensureVisible(board);
          await t.drag(board, const Offset(0, 120));
          await t.pump();
          await t.pump(const Duration(milliseconds: 600));
        } else {
          await tap(t, action);
        }
        if (!night) {
          expect(ToothCare.today().pending, slot);
          await t.pump(const Duration(seconds: 1));
          await t.pump();
        }
        expect(find.text('What a bright smile!'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('care_bed')),
          night ? findsOneWidget : findsNothing,
        );
        await tap(t, action);
        expect(buddy().plaque, 0);
        expect(buddy().status, ToothStatus.happy);
        final outfits = find.descendant(
          of: find.byType(AnimatedTooth),
          matching: find.byType(ToothOutfit),
        );
        expect(outfits, findsWidgets);
        for (final face in t.widgetList<ToothOutfit>(outfits)) {
          expect(face.showEvolutionStars, isFalse);
        }
        expect(find.text('Brush my tooth'), findsNothing);
        expect(slots.length, 2);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('play, rinse, tuck in, reopen and wake without a second reward', (
    t,
  ) async {
    final slot = today().last..isCompleted = true;
    await slot.save();
    expect(await ToothCare.wash(slot), isTrue);
    final before = ToothRewards.read().coins;
    await show(t, const Scaffold(body: Center(child: BreathingTooth())));
    Future<void> press(String key) => tap(t, find.byKey(ValueKey(key)));
    expect(find.text('Play with me'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    await tap(t, find.byType(AnimatedTooth));
    expect(find.byKey(const ValueKey('bubble-0')), findsOneWidget);
    await press('room-wash');
    expect(find.byType(ToothWashScreen), findsNothing);
    await press('paste-cabinet-door');
    await press('paste-orange');
    final board = find.byKey(const ValueKey('wash-board'));
    await t.ensureVisible(board);
    await t.drag(board, const Offset(130, 0));
    await t.pump();
    await press('wash_rinse');
    expect(find.text('Washing away the foam…'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await press('care_bed');
    final lamp = find.byKey(const ValueKey('bed-lamp'));
    await t.ensureVisible(lamp);
    await t.drag(lamp, const Offset(0, -120));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(ToothCare.today().asleep, isTrue);
    await press('room-back');
    await press('bed-lamp');
    expect(lamp, findsOneWidget);
    expect(find.text('Sweet dreams!'), findsOneWidget);
    await press('care_wake');
    expect(ToothCare.today().asleep, isFalse);
    await press('care_sleep');
    expect(ToothCare.today().asleep, isTrue);
    expect(ToothRewards.read().coins, before);
    expect(ToothCare.today().plaque, 0);
    expect(ToothCare.today().pending, isNull);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  test(
    'new days inherit the preceding morning and night durations separately',
    () async {
      final pair = today();
      pair.first.durationMinutes = 3;
      pair.last.durationMinutes = 5;
      await pair.first.save();
      await pair.last.save();
      final now = DateTime.now();
      List<int> minutes(int offset) =>
          HivService.getSchedulesForDate(
            AppUtils.dateKey(DateTime(now.year, now.month, now.day + offset)),
          ).map((s) => s.durationMinutes).toList();
      expect(minutes(1), [3, 5]);
      expect(minutes(-1), [2, 2]);
    },
  );

  testWidgets('guide saves the chosen duration and opens the wash mat', (
    t,
  ) async {
    final slot = await morningOnly();
    slot.time = '11:59 PM';
    await show(t, ScheduleDetailsScreen(schedule: slot));
    await tap(t, find.byKey(const ValueKey('edit-brush-duration')));
    await tap(t, find.byKey(const ValueKey('brush-minutes-3')));
    expect(today().first.durationMinutes, 3);
    expect(find.text('03:00'), findsOneWidget);
    await tap(t, find.text('Start Brushing'));
    await t.pump(const Duration(seconds: 120));
    expect(slot.isCompleted, isFalse);
    await t.pump(const Duration(seconds: 60));
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 1));
    expect(slot.isCompleted, true);
    expect(find.byType(ToothWashScreen), findsOneWidget);
    expect(find.byType(PetRoom), findsOneWidget);
    expect(find.byKey(const ValueKey('room-brush')), findsOneWidget);
    await tap(t, find.byIcon(Icons.close_rounded));
    expect(find.text('Brushing Completed!'), findsOneWidget);
    expect(ToothCare.today().pending, slot);
  });

  testWidgets('only the tune button edits minutes on a calendar card', (
    t,
  ) async {
    final slot = today().first..time = '07:00 AM';
    await show(t, Scaffold(body: BrushingTimerCard(schedule: slot)));
    final timer = find.text('02 : 00');
    final edit = find.byIcon(Icons.tune_rounded);
    final details = find.byType(ScheduleDetailsScreen);
    final choice = find.byKey(const ValueKey('brush-minutes-3'));
    for (final blankSpace in [false, true]) {
      final timeRect = t.getRect(timer);
      final cardRect = t.getRect(find.byType(BrushingTimerCard));
      await t.tapAt(
        blankSpace
            ? Offset(cardRect.right - 40, timeRect.center.dy)
            : timeRect.center,
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(choice, findsNothing);
      expect(t.widget<ScheduleDetailsScreen>(details).schedule, same(slot));
      Navigator.pop(t.element(details));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      await t.pump();
    }
    await tap(t, edit);
    expect(details, findsNothing);
    await tap(t, choice);
    expect(slot.durationMinutes, 3);
    expect(find.text('03 : 00'), findsOneWidget);
  });

  testWidgets('calendar timer launches the game for a night session', (
    t,
  ) async {
    final slot = today().last..time = '11:59 PM';
    await show(t, Scaffold(body: BrushingTimerCard(schedule: slot)));
    final edit = find.byKey(const ValueKey('edit-brush-duration'));
    for (final minutes in [4, 2, 5]) {
      await tap(t, edit);
      await tap(t, find.byKey(ValueKey('brush-minutes-$minutes')));
      expect(today().last.durationMinutes, minutes);
      expect(today().first.durationMinutes, 2);
      expect(find.text('0$minutes : 00'), findsOneWidget);
    }
    await tap(t, find.text('Start Brushing'));
    expect(edit, findsNothing);
    await t.pump(const Duration(seconds: 299));
    expect(slot.isCompleted, isFalse);
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(ToothWashScreen), findsOneWidget);
    expect(ToothCare.today().pending, slot);
    expect(find.byType(PetRoom), findsOneWidget);
    final shower = find.byKey(const ValueKey('shower-head'));
    expect(shower, findsNothing);
    final board = t.getRect(find.byKey(const ValueKey('wash-board')));
    final drag = await t.startGesture(
      t.getCenter(find.byKey(const ValueKey('room-brush'))),
    );
    for (final spot in spots) {
      final center = board.topLeft + spot * board.width;
      for (final x in [-.14, .14, -.14]) {
        await drag.moveTo(center + Offset(x * board.width, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
    }
    await drag.up();
    await t.pump();
    expect(ToothCare.today().pending, slot);
    expect(shower, findsOneWidget);
    final cancelled = await t.startGesture(t.getCenter(shower));
    await cancelled.moveBy(const Offset(0, 170));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(t.getBottomLeft(shower).dy, lessThan(board.center.dy));
    await cancelled.cancel();
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    expect(ToothCare.today().pending, slot);
    final water = await t.startGesture(t.getCenter(shower));
    await water.moveBy(const Offset(0, 35));
    await t.pump();
    await t.pump(const Duration(milliseconds: 850));
    EnamelPainter foam() =>
        t
            .widgetList<CustomPaint>(
              find.descendant(
                of: find.byKey(const ValueKey('wash-board')),
                matching: find.byType(CustomPaint),
              ),
            )
            .map((w) => w.foregroundPainter)
            .whereType<EnamelPainter>()
            .single;
    final halfway = foam().rinse;
    expect(halfway, inExclusiveRange(.2, .75));
    expect(ToothCare.today().pending, slot);
    await water.moveBy(const Offset(-15, 15));
    await t.pump(const Duration(milliseconds: 400));
    expect(foam().rinse, greaterThan(halfway));
    await water.up();
    await t.pump();
    expect(foam().rinse, greaterThan(halfway));
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    expect(ToothCare.today().friendSlot, slot);
    expect(find.text('What a bright smile!'), findsOneWidget);
  });

  testWidgets('switching paste keeps the earlier foam until a manual rinse', (
    t,
  ) async {
    final slot = today().last..isCompleted = true;
    await slot.save();
    final before = ToothRewards.read().coins;
    await show(t, ToothWashScreen(slot: slot));
    Future<void> press(String key) => tap(t, find.byKey(ValueKey(key)));
    final board = find.byKey(const ValueKey('wash-board'));
    final cup = find.byKey(const ValueKey('room-brush'));
    EnamelPainter foam() =>
        t
            .widgetList<CustomPaint>(
              find.descendant(of: board, matching: find.byType(CustomPaint)),
            )
            .map((w) => w.foregroundPainter)
            .whereType<EnamelPainter>()
            .single;
    Future<void> brush(int i) async {
      final rect = t.getRect(board);
      final spot = rect.topLeft + spots[i] * rect.width;
      final gesture = await t.startGesture(t.getCenter(cup));
      for (final dx in [-.14, .14, -.14]) {
        await gesture.moveTo(spot + Offset(dx * rect.width, 0));
        await t.pump(const Duration(milliseconds: 20));
      }
      await gesture.up();
      await t.pump();
    }

    expect(find.byKey(const ValueKey('paste-berry')), findsNothing);
    await press('paste-cabinet-door');
    expect(
      t.widget<FamilyBanner>(find.byType(FamilyBanner)).placement,
      AdPlacement.toothpaste,
    );
    await press('paste-berry');
    expect(find.byType(FamilyBanner), findsNothing);
    expect(find.byKey(const ValueKey('paste-berry')), findsNothing);
    expect(t.widget<BrushCup>(find.byType(BrushCup)).paste, Paste.berry);
    await brush(0);
    expect(foam().residue![0], 0);
    expect(foam().foamColors![0], Paste.berry.color);
    await press('room-play');
    await press('room-wash');
    await press('paste-cabinet-door');
    await press('paste-grape');
    await brush(2);
    expect(foam().residue![2], 0);
    expect(foam().foamColors![2], Paste.grape.color);
    expect(foam().foamColors![0], Paste.berry.color);
    expect(find.byKey(const ValueKey('shower-head')), findsNothing);
    expect(ToothCare.today().pending, slot);
    expect(ToothRewards.read().coins, before);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('catch up saves the real brush and offers the same wash', (
    t,
  ) async {
    final slot = await morningOnly();
    await show(t, const CatchUpScreen());
    await tap(t, find.text('I Just Brushed!'));
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(ToothWashScreen), findsOneWidget);
    expect(ToothCare.today().pending, slot);
  });
}
