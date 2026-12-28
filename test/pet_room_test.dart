import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/animated_tooth.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/breething_tooth.dart';
import 'package:smiley_toothy/screens/tooth_care/pet_room.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/service/tooth_care.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';

void main() {
  late Box settings;
  late ScheduleModel night;
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    settings = await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  setUp(() async {
    await settings.clear();
    await HivService.scheduleBox.clear();
    localization.init();
    night =
        HivService.getSchedulesForDate(AppUtils.dateKey(DateTime.now())).last;
  });
  Finder item(String key) => find.byKey(ValueKey(key));
  Future<void> press(WidgetTester t, String key) async {
    await t.ensureVisible(item(key));
    await t.pump();
    await t.tap(item(key));
    await t.pump();
    await t.pump(const Duration(milliseconds: 470));
  }

  Future<void> show(
    WidgetTester t, {
    VoidCallback? calendar,
    bool compact = false,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = compact ? const Size(320, 568) : const Size(390, 820);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: BreathingTooth(
              look: ProfileLook.blossom,
              openCalendar: calendar,
            ),
          ),
        ),
      ),
    );
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byType(AnimatedTooth));
    await t.pump();
    await t.pump(const Duration(milliseconds: 520));
    expect(find.byType(PetRoom), findsOneWidget);
  }

  testWidgets(
    'play and feed work without granting coins or cleaning before a routine',
    (t) async {
      bool calendar = false;
      await show(t, calendar: () => calendar = true);
      for (int i = 0; i < 6; i++) {
        await press(t, 'bubble-$i');
      }
      expect(find.text('You popped them all!'), findsOneWidget);
      await press(t, 'room_again');
      expect(find.text('0/6'), findsOneWidget);
      await press(t, 'room-feed');
      final apple = item('snack-apple');
      await t.drag(
        apple,
        t.getCenter(item('hungry-tooth')) - t.getCenter(apple),
      );
      await t.pump();
      expect(find.text('Yum! Thank you!'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      await press(t, 'snack-melon');
      expect(find.text('Yum! Thank you!'), findsOneWidget);
      await press(t, 'room-style');
      await press(t, 'wear-bow');
      expect(ToothRewards.read().hat, Headwear.bow);
      expect(find.byKey(const ValueKey('wear-crown')), findsNothing);
      await press(t, 'room-sleep');
      expect(item('care_sleep'), findsNothing);
      await press(t, 'room-wash');
      expect(item('shower-head'), findsNothing);
      expect(ToothCare.today().plaque, 1);
      expect(ToothRewards.read().coins, 0);
      await press(t, 'room_schedule');
      expect(calendar, isTrue);
      expect(find.byType(PetRoom), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
  for (final language in ['si', 'ta']) {
    testWidgets('compact $language room, shower and night controls', (t) async {
      night.isCompleted = true;
      await night.save();
      await ToothCare.wash(night);
      final coins = ToothRewards.read().coins;
      await localization.setLanguage(language);
      t.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await show(t, compact: true);
      await press(t, 'room-feed');
      await press(t, 'snack-carrot');
      await press(t, 'room-style');
      await press(t, 'wear-cap');
      await press(t, 'room-wash');
      await press(t, 'shower-head');
      expect(find.text(localization.t('wash_clean')), findsOneWidget);
      await press(t, 'room-sleep');
      await press(t, 'care_sleep');
      expect(ToothCare.today().asleep, isTrue);
      await press(t, 'care_wake');
      expect(ToothCare.today().asleep, isFalse);
      expect(ToothRewards.read().coins, coins);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}
