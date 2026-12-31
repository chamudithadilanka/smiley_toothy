import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smiley_toothy/ads/family_banner.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/animated_tooth.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/breething_tooth.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/tooth_shop_icon.dart';
import 'package:smiley_toothy/screens/shop/tooth_shop_screen.dart';
import 'package:smiley_toothy/screens/tooth_care/pet_room.dart';
import 'package:smiley_toothy/screens/tooth_care/bedtime_scene.dart';
import 'package:smiley_toothy/screens/tooth_care/care_sound.dart';
import 'package:smiley_toothy/screens/tooth_care/room_art.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/service/tooth_care.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';

void main() {
  late Box settings;
  late ScheduleModel night;
  setUpAll(() async {
    Hive.registerAdapter(ScheduleModelAdapter());
    Hive.registerAdapter(UserModelAdapter());
    await Hive.openBox<UserModel>('userBox', bytes: Uint8List(0));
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

  testWidgets('the wardrobe bag keeps a full touch target and opens the shop', (
    t,
  ) async {
    await show(t, compact: true);
    await press(t, 'room-style');
    final button = item('wardrobe-shop');
    await t.ensureVisible(button);
    await t.pump();
    expect(t.getSize(button), const Size.square(48));
    expect(
      find.descendant(of: button, matching: find.byType(ShopBagIcon)),
      findsOneWidget,
    );
    expect(t.widget<IconButton>(button).tooltip, localization.t('pet_shop'));
    await press(t, 'wardrobe-shop');
    expect(find.byType(ToothShopScreen), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'room art fills the screen behind the controls up to the fixed tabs',
    (t) async {
      await show(t, compact: true);
      t.view.padding = const FakeViewPadding(top: 28, bottom: 16);
      t.view.viewPadding = const FakeViewPadding(top: 28, bottom: 16);
      for (final size in const [
        Size(320, 568),
        Size(412, 915),
        Size(740, 390),
      ]) {
        t.view.physicalSize = size;
        await t.pump();
        final nav = t.getRect(find.byType(Divider));
        Rect? foodTooth;
        for (final room in [
          Activity.feed,
          ...Activity.values.where((r) => r != Activity.feed),
        ]) {
          await press(t, 'room-${room.name}');
          final art = find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter is RoomArt,
          );
          expect(t.getRect(art), Rect.fromLTWH(0, 0, size.width, nav.top));
          expect(t.getRect(find.byType(Divider)), nav);
          expect(t.getTopLeft(item('room-back')).dy, greaterThanOrEqualTo(28));
          final scene = t.getRect(find.byKey(ValueKey(room)));
          final tooth = t.getRect(
            find.descendant(
              of: find.byKey(ValueKey(room)),
              matching: find.byType(AnimatedTooth),
            ),
          );
          if (room == Activity.feed) foodTooth = tooth;
          expect(
            tooth,
            foodTooth,
            reason: 'Toothy moved in ${room.name} at $size',
          );
          expect(t.getBottomLeft(item('health-fill')).dy, lessThan(scene.top));
          expect(find.text('40%'), findsOneWidget);
          expect(scene.width, closeTo(size.width, .1));
          expect(
            scene.bottom,
            closeTo(t.getTopLeft(find.byType(Divider)).dy, .1),
          );
          expect(t.takeException(), isNull);
        }
      }
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'play and feed work without granting coins or cleaning before a routine',
    (t) async {
      await settings.put('totalRewards', 5);
      bool calendar = false;
      await show(t, calendar: () => calendar = true);
      final hintTop = t.getTopLeft(find.text('Pop all six bubbles!')).dy;
      final progressY = t.getCenter(find.text('0/6')).dy;
      for (int i = 0; i < 6; i++) {
        await press(t, 'bubble-$i');
        if (i < 5) expect(find.text('${i + 1}/6'), findsOneWidget);
      }
      expect(t.getTopLeft(find.text('You popped them all!')).dy, hintTop);
      expect(t.getCenter(item('room_again')).dy, closeTo(progressY, 1));
      await press(t, 'room_again');
      expect(find.text('0/6'), findsOneWidget);
      await press(t, 'room-feed');
      final initialWidth = t.getSize(item('health-fill')).width;
      expect(find.text('40%'), findsOneWidget);
      expect(item('snack-apple'), findsNothing);
      await press(t, 'plate-add');
      await press(t, 'buy-apple');
      await press(t, 'buy-melon');
      expect(item('buy-apple'), findsNothing);
      expect(t.widget<FilledButton>(item('buy-carrot')).onPressed, isNull);
      await press(t, 'plate-done');
      expect(item('snack-carrot'), findsNothing);
      expect(item('plate-add'), findsNothing);
      final apple = item('snack-apple');
      await t.drag(
        apple,
        t.getCenter(item('hungry-tooth')) - t.getCenter(apple),
      );
      await t.pump();
      expect(find.text('Yum! Thank you!'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      expect(apple, findsNothing);
      expect(find.text('60%'), findsOneWidget);
      expect(
        t.getSize(item('health-fill')).width,
        closeTo(initialWidth * 1.5, 1),
      );
      await press(t, 'snack-melon');
      expect(find.text('Yum! Thank you!'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      expect(find.text('90%'), findsOneWidget);
      expect(item('plate-add'), findsOneWidget);
      expect(ToothRewards.read().plate, isEmpty);
      await press(t, 'room-style');
      expect(find.text('90%'), findsOneWidget);
      expect(t.getTopLeft(find.text('Original')).dy, closeTo(hintTop, 1));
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
  testWidgets('centered pet, fridge door and dragging snacks to the tray', (
    t,
  ) async {
    await settings.put('totalRewards', 8);
    await show(t);
    await press(t, 'room-feed');
    expect(t.getCenter(item('hungry-tooth')).dx, closeTo(195, .01));
    await press(t, 'fridge-door');
    expect(
      t.widget<FamilyBanner>(find.byType(FamilyBanner)).placement,
      AdPlacement.fridge,
    );
    await press(t, 'fridge-hinge');
    expect(find.byType(FamilyBanner), findsNothing);
    expect(item('fridge-cabinet'), findsNothing);
    expect(ToothRewards.read().coins, 8);
    await t.drag(item('fridge-door'), const Offset(-64, 0));
    await t.pump();
    await t.pump(const Duration(milliseconds: 550));
    final fruit = item('take-melon');
    await t.drag(fruit, const Offset(0, 36));
    await t.pump();
    expect(ToothRewards.read().coins, 8);
    await t.drag(fruit, t.getCenter(item('fridge-tray')) - t.getCenter(fruit));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(item('tray-melon'), findsOneWidget);
    expect(ToothRewards.read().coins, 5);
    await press(t, 'take-apple');
    expect(item('tray-apple'), findsOneWidget);
    expect(ToothRewards.read().coins, 3);
    await t.drag(item('fridge-hinge'), const Offset(200, 0));
    await t.pump();
    await t.pump(const Duration(milliseconds: 550));
    expect(item('fridge-cabinet'), findsNothing);
    expect(item('snack-melon'), findsOneWidget);
    expect(item('snack-apple'), findsOneWidget);
    expect(item('snack-carrot'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('bite follows the food, then the mouth returns to idle', (
    t,
  ) async {
    await settings.put('totalRewards', 2);
    await show(t);
    await press(t, 'room-feed');
    await press(t, 'fridge-door');
    await press(t, 'buy-carrot');
    await press(t, 'plate-done');
    await press(t, 'snack-carrot');
    final tooth = find.descendant(
      of: find.byType(PetRoom),
      matching: find.byType(AnimatedTooth),
    );
    final motion = t.widget<AnimatedTooth>(tooth).bite!;
    expect(motion.value, inInclusiveRange(.28, .32));
    expect(item('snack-carrot'), findsNothing);
    await t.pump(const Duration(milliseconds: 320));
    expect(motion.value, inInclusiveRange(.49, .53));
    await t.pump(const Duration(seconds: 1));
    expect(motion.isCompleted, isTrue);
    expect(item('snack-carrot'), findsNothing);
    expect(item('plate-add'), findsOneWidget);
    await press(t, 'plate-add');
    await press(t, 'buy-carrot');
    await press(t, 'plate-done');
    expect(item('snack-carrot'), findsOneWidget);
    expect(ToothRewards.read().coins, 0);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('wardrobe previews and equips a sheet without waking Toothy', (
    t,
  ) async {
    night.isCompleted = true;
    await night.save();
    await ToothCare.wash(night);
    await settings.put('totalRewards', 5);
    await show(t, compact: true);
    await press(t, 'room-sleep');
    final bed = t.getRect(item('bed-lamp'));
    final cabinet = t.getRect(item('sheet-wardrobe'));
    expect(bed.center.dx, closeTo(t.getCenter(find.byType(PetRoom)).dx, .1));
    expect(cabinet.center.dx, greaterThan(bed.center.dx));
    expect(cabinet.center.dy, lessThan(bed.top));
    await press(t, 'bed-lamp');
    await press(t, 'sheet-wardrobe');
    expect(
      t.widget<FamilyBanner>(find.byType(FamilyBanner)).placement,
      AdPlacement.sheets,
    );
    await press(t, 'sheet-bunny');
    expect(t.widget<FilledButton>(item('apply-sheet')).onPressed, isNull);
    await press(t, 'sheet-car');
    expect(ToothRewards.read().coins, 10);
    expect(ToothRewards.read().sheet, BedSheet.original);
    await press(t, 'apply-sheet');
    await t.pump(const Duration(milliseconds: 500));
    expect(ToothRewards.read().coins, 0);
    expect(
      t.widget<BedtimeScene>(find.byType(BedtimeScene)).sheet,
      BedSheet.car,
    );
    expect(ToothCare.today().asleep, isTrue);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('curtains open and close independently of the lamp and sleep', (
    t,
  ) async {
    night.isCompleted = true;
    await night.save();
    await ToothCare.wash(night);
    await show(t, compact: true);
    await press(t, 'room-sleep');
    final coins = ToothRewards.read().coins;
    expect(
      find.bySemanticsLabel(localization.t('curtains_close')),
      findsOneWidget,
    );
    await press(t, 'bed-curtains');
    expect(
      find.bySemanticsLabel(localization.t('curtains_open')),
      findsOneWidget,
    );
    expect(ToothCare.today().asleep, isFalse);
    await press(t, 'room-play');
    await press(t, 'room-sleep');
    expect(
      find.bySemanticsLabel(localization.t('curtains_open')),
      findsOneWidget,
    );
    await press(t, 'bed-lamp');
    expect(ToothCare.today().asleep, isTrue);
    await press(t, 'bed-curtains');
    expect(
      find.bySemanticsLabel(localization.t('curtains_close')),
      findsOneWidget,
    );
    expect(ToothCare.today().asleep, isTrue);
    expect(ToothRewards.read().coins, coins);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('shower follows the finger and stops on release or cancel', (
    t,
  ) async {
    night.isCompleted = true;
    await night.save();
    await ToothCare.wash(night);
    await show(t);
    await press(t, 'room-wash');
    final head = item('shower-head');
    final start = t.getCenter(head);
    ShowerArt spray() =>
        t
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((w) => w.painter)
            .whereType<ShowerArt>()
            .single;
    final g = await t.startGesture(start);
    await g.moveBy(const Offset(-50, 30));
    await t.pump();
    await g.moveBy(const Offset(-21, 50));
    await t.pump(const Duration(seconds: 3));
    expect(spray().running, isTrue);
    expect(t.getCenter(head).dx, lessThan(start.dx - 50));
    expect(t.getCenter(head).dy, greaterThan(start.dy + 60));
    await g.up();
    await t.pump();
    expect(spray().running, isFalse);
    await t.pump(const Duration(milliseconds: 600));
    expect(t.getCenter(head), start);
    final hold = await t.startGesture(start);
    await t.pump(const Duration(milliseconds: 350));
    expect(spray().running, isTrue);
    await hold.cancel();
    await t.pump();
    expect(spray().running, isFalse);
    await press(t, 'shower-head');
    expect(spray().running, isTrue);
    await t.pump(const Duration(seconds: 2));
    expect(spray().running, isFalse);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'care sound preference survives a visit without changing progress',
    (t) async {
      await show(t);
      expect(CareSound.muted, isFalse);
      await press(t, 'care-audio');
      expect(CareSound.muted, isTrue);
      await press(t, 'room-back');
      await t.tap(find.byType(AnimatedTooth));
      await t.pump();
      await t.pump(const Duration(milliseconds: 520));
      expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
      await press(t, 'care-audio');
      expect(CareSound.muted, isFalse);
      expect(ToothRewards.read().coins, 0);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('three shelves, a full tray and drinking juice', (t) async {
    await settings.put('totalRewards', 40);
    await show(t);
    await press(t, 'room-feed');
    await press(t, 'fridge-door');
    var balance = ToothRewards.read().coins;
    double previous = 0;
    for (final row in [
      [Treat.carrot, Treat.broccoli, Treat.corn],
      [Treat.apple, Treat.melon, Treat.strawberry],
      [Treat.orangeJuice, Treat.grapeJuice, Treat.limeJuice],
    ]) {
      final y = t.getCenter(item('take-${row.first.name}')).dy;
      expect(y, greaterThan(previous));
      previous = y;
      for (final food in row) {
        expect(t.getCenter(item('take-${food.name}')).dy, y);
        await press(t, 'take-${food.name}');
        balance -= food.price;
        expect(ToothRewards.read().coins, balance);
        expect(item('tray-${food.name}'), findsOneWidget);
      }
    }
    await press(t, 'plate-done');
    expect(item('snack-broccoli'), findsOneWidget);
    await press(t, 'tray-next');
    expect(item('snack-strawberry'), findsOneWidget);
    await press(t, 'tray-next');
    await press(t, 'snack-grapeJuice');
    expect(find.text('So refreshing! Thank you!'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    expect(find.text('80%'), findsOneWidget);
    expect(ToothRewards.read().plate, isNot(contains(Treat.grapeJuice)));
    await press(t, 'snack-orangeJuice');
    await t.pump(const Duration(seconds: 2));
    expect(find.text('100%'), findsOneWidget);
    expect(item('meal-celebration'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    expect(item('meal-celebration'), findsNothing);
    await press(t, 'snack-limeJuice');
    expect(item('meal-decline'), findsOneWidget);
    expect(item('snack-limeJuice'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await press(t, 'tray-previous');
    expect(item('snack-apple'), findsOneWidget);
    final apple = t.getCenter(item('snack-apple'));
    final gesture = await t.startGesture(apple);
    await gesture.moveBy(const Offset(0, -30));
    await t.pump();
    await gesture.moveTo(t.getCenter(item('hungry-tooth')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 340));
    expect(item('meal-decline'), findsOneWidget);
    await gesture.up();
    await t.pump(const Duration(seconds: 2));
    expect(item('meal-decline'), findsNothing);
    expect(ToothRewards.read().plate, contains(Treat.apple));
    expect(ToothRewards.read().plate, contains(Treat.limeJuice));
    await press(t, 'tray-previous');
    expect(item('snack-corn'), findsOneWidget);
    expect(ToothRewards.read().coins, balance);
    await t.pumpWidget(const SizedBox.shrink());
  });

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
      await press(t, 'fridge-button');
      await press(t, 'buy-carrot');
      await press(t, 'plate-done');
      await press(t, 'snack-carrot');
      await press(t, 'room-style');
      await press(t, 'wear-cap');
      await press(t, 'room-wash');
      await press(t, 'shower-head');
      expect(find.text(localization.t('wash_clean')), findsOneWidget);
      await press(t, 'room-sleep');
      await press(t, 'sheet-wardrobe');
      await press(t, 'sheet-rocket');
      expect(find.text(localization.t('sheet_rocket')), findsOneWidget);
      await t.tap(find.byType(CloseButton));
      await t.pump();
      await t.pump(const Duration(milliseconds: 470));
      await press(t, 'care_sleep');
      expect(ToothCare.today().asleep, isTrue);
      await press(t, 'care_wake');
      expect(ToothCare.today().asleep, isFalse);
      expect(ToothRewards.read().coins, coins - Treat.carrot.price);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}
