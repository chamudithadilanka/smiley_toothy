import 'dart:io';
import 'dart:typed_data';

import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'package:smiley_toothy/screens/shop/tooth_shop_screen.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';
import 'package:smiley_toothy/service/daily_checkin_service.dart';
import 'package:smiley_toothy/service/tooth_care.dart';
import 'package:smiley_toothy/service/dental_health_service.dart';
import 'package:smiley_toothy/models/dental_health_model.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:smiley_toothy/ads/family_banner.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/service/hive_service.dart';

class _RewardAd extends Fake implements RewardedAd {
  @override
  FullScreenContentCallback<RewardedAd>? fullScreenContentCallback;
  late OnUserEarnedRewardCallback grant;
  int shown = 0, disposed = 0;

  @override
  Future<void> show({
    required OnUserEarnedRewardCallback onUserEarnedReward,
  }) async {
    shown++;
    grant = onUserEarnedReward;
  }

  void earn() => grant(this, RewardItem(1, 'test'));
  void close() =>
      fullScreenContentCallback!.onAdDismissedFullScreenContent!(this);

  @override
  Future<void> dispose() async {
    disposed++;
  }
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
}

void main() {
  late Box settings;
  setUpAll(() async {
    Hive.registerAdapter(UserModelAdapter());
    Hive.registerAdapter(ScheduleModelAdapter());
    Hive.registerAdapter(DentalHealthRecordAdapter());
    await Hive.openBox<DentalHealthRecord>(
      'dentalHealthBox',
      bytes: Uint8List(0),
    );
    await Hive.openBox<UserModel>('userBox', bytes: Uint8List(0));
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    settings = await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  setUp(() async {
    await settings.clear();
    localization.init();
    await HivService.userBox.clear();
    await HivService.scheduleBox.clear();
  });

  test('sheets use coins once and keep the hat, theme and XP', () async {
    await settings.put('totalRewards', 50);
    await ToothRewards.equip(Headwear.crown, purchase: true);
    await ToothRewards.equip(SmileTheme.lagoon, purchase: true);
    expect(ToothRewards.read().sheet, BedSheet.original);
    expect(await ToothRewards.equip(BedSheet.rocket), isFalse);
    expect(await ToothRewards.equip(BedSheet.bunny, purchase: true), isFalse);
    expect(ToothRewards.read().coins, 20);
    final attempts = await Future.wait([
      ToothRewards.equip(BedSheet.rocket, purchase: true),
      ToothRewards.equip(BedSheet.rocket, purchase: true),
    ]);
    expect(attempts, [true, false]);
    expect(await ToothRewards.equip(BedSheet.original), isTrue);
    expect(await ToothRewards.equip(BedSheet.rocket), isTrue);
    final state = ToothRewards.read();
    expect(state.sheet, BedSheet.rocket);
    expect(state.coins, 0);
    expect(state.xp, 50);
    expect(state.hat, Headwear.crown);
    expect(state.theme, SmileTheme.lagoon);
  });

  UserModel profile(String id) => UserModel(
    name: 'Ara',
    lastName: 'Test',
    gender: 'Female',
    age: 20,
    playerId: id,
  );

  test(
    'upgraded profile keeps activity and a new profile starts empty',
    () async {
      final date = DateTime(2026, 1, 1, 8);
      await settings.put('legacyRoutineOwner', 'first');
      await HivService.saveUser(profile('first'));
      final slot = HivService.getSchedulesForDate('2026-01-01').first;
      slot.isCompleted = true;
      await slot.save();
      await DentalHealthService.recordBrushing(
        isMorning: true,
        durationSeconds: 82,
        dateKey: slot.dateKey,
      );
      expect(await ToothCare.wash(slot, at: date), isTrue);
      await HivService.logout();
      await HivService.saveUser(profile('second'));
      expect(DentalHealthService.report(now: date).sessions, 0);
      expect(DentalHealthService.report(now: date).seconds, 0);
      expect(ToothCare.washedOn(date), isFalse);
      expect(
        HivService.getSchedulesForDate(slot.dateKey).first.isCompleted,
        isFalse,
      );
      await HivService.saveUser(profile('first'));
      expect(DentalHealthService.report(now: date).seconds, 82);
      expect(ToothCare.washedOn(date), isTrue);
    },
  );

  test('check-in, wash and claims are unique even for repeated taps', () async {
    final now = DateTime(2026, 1, 1, 8);
    await HivService.saveUser(profile('a'));
    expect(
      await Future.wait([
        for (var i = 0; i < 2; i++)
          DailyCheckInService.performDailyCheckIn(now: now),
      ]),
      [10, 0],
    );
    expect(await ToothRewards.claim(Trophy.firstWash), isFalse);
    final slot = HivService.getSchedulesForDate('2026-01-01').first;
    expect(await ToothCare.wash(slot, at: now), isFalse);
    slot.isCompleted = true;
    await slot.save();
    expect(
      await Future.wait([
        for (var i = 0; i < 2; i++) ToothCare.wash(slot, at: now),
      ]),
      [true, false],
    );
    expect(ToothRewards.read().xp, 15);
    expect(
      await Future.wait([
        for (var i = 0; i < 2; i++) ToothRewards.claim(Trophy.firstWash),
      ]),
      [true, false],
    );
    expect(ToothRewards.read().coins, 25);
    expect(await ToothRewards.equip(Headwear.crown), isFalse);
    expect(
      await ToothRewards.equip(SmileTheme.galaxy, purchase: true),
      isFalse,
    );
    expect(
      await Future.wait([
        for (var i = 0; i < 2; i++)
          ToothRewards.equip(Headwear.crown, purchase: true),
      ]),
      [true, false],
    );
    expect(ToothRewards.read().coins, 15);
    expect(await ToothRewards.equip(Headwear.original), isTrue);
    expect(await ToothRewards.equip(Headwear.crown), isTrue);
    expect(ToothRewards.read().coins, 15);
    expect(ToothRewards.read().xp, 15);
    await HivService.saveUser(profile('b'));
    expect(ToothRewards.read().coins, 0);
    expect(ToothRewards.read().owned, isEmpty);
    expect(ToothRewards.read().claimed, isEmpty);
    await HivService.saveUser(profile('a'));
    expect(ToothRewards.read().hat, Headwear.crown);
    expect(ToothRewards.read().coins, 15);
  });

  test(
    'existing points evolve the tooth and spending preserves lifetime progress',
    () async {
      await settings.putAll({'totalRewards': 25, 'strikeCount': 7});
      expect(ToothRewards.read().stage, Growth.sparkle);
      await settings.put('totalRewards', 70);
      expect(ToothRewards.read().stage, Growth.wings);
      await ToothRewards.equip(SmileTheme.lagoon, purchase: true);
      await ToothRewards.equip(Headwear.crown, purchase: true);
      await ToothRewards.equip(Headwear.flower, purchase: true);
      expect(ToothRewards.read().coins, 25);
      expect(ToothRewards.read().stage, Growth.wings);
      expect(ToothRewards.read().ready(Trophy.collector), isTrue);
      expect(ToothRewards.read().ready(Trophy.streak), isTrue);
      await settings.put('totalRewards', 160);
      expect(ToothRewards.read().stage, Growth.radiant);
    },
  );

  test('a full pet saves the next snack until health drops', () async {
    final now = DateTime(2026, 12, 29, 8);
    await settings.put('totalRewards', 20);
    for (final food in [Treat.grapeJuice, Treat.apple, Treat.carrot]) {
      await ToothRewards.buyTreat(food);
    }
    await ToothRewards.feed(Treat.grapeJuice, at: now);
    await ToothRewards.feed(Treat.apple, at: now);
    expect(ToothRewards.read().fullAt(now), isTrue);
    final balance = ToothRewards.read().coins;
    expect(
      await ToothRewards.feed(
        Treat.carrot,
        at: now.add(const Duration(minutes: 119)),
      ),
      isFalse,
    );
    expect(ToothRewards.read().plate, [Treat.carrot]);
    final later = now.add(const Duration(hours: 2));
    expect(ToothRewards.read().healthAt(later), 95);
    expect(await ToothRewards.feed(Treat.carrot, at: later), isTrue);
    expect(ToothRewards.read().plate, isEmpty);
    expect(ToothRewards.read().coins, balance);
  });

  test('food purchases and bites charge once and do not change XP', () async {
    final now = DateTime(2026, 12, 29, 8);
    await settings.put('totalRewards', 2);
    expect(await ToothRewards.buyTreat(Treat.melon), isFalse);
    expect(
      await Future.wait([
        for (var i = 0; i < 2; i++) ToothRewards.buyTreat(Treat.apple),
      ]),
      [true, false],
    );
    expect(ToothRewards.read().coins, 0);
    expect(ToothRewards.read().healthAt(now), 40);
    expect(
      await Future.wait([
        for (var i = 0; i < 2; i++) ToothRewards.feed(Treat.apple, at: now),
      ]),
      [true, false],
    );
    final state = ToothRewards.read();
    expect(state.plate, isEmpty);
    expect(state.xp, 2);
    expect(state.healthAt(now), 60);
    expect(state.healthAt(now.add(const Duration(hours: 2))), 55);
    expect(state.healthAt(now.add(const Duration(days: 3))), 25);
  });

  test(
    'shop saves profile, balance and equipment across a Hive restart',
    () async {
      final temp = await Directory.systemTemp.createTemp('toothy_store_');
      Future<void> openStore() async {
        await Hive.openBox<UserModel>('userBox', path: temp.path);
        settings = await Hive.openBox('settingsBox', path: temp.path);
      }

      await HivService.userBox.close();
      await settings.close();
      addTearDown(() async {
        await Hive.deleteBoxFromDisk('userBox', path: temp.path);
        await Hive.deleteBoxFromDisk('settingsBox', path: temp.path);
        await temp.delete();
        await Hive.openBox<UserModel>('userBox', bytes: Uint8List(0));
        settings = await Hive.openBox('settingsBox', bytes: Uint8List(0));
      });
      await openStore();
      await HivService.saveUser(profile('saved'));
      for (var d = 1; d <= 3; d++) {
        await DailyCheckInService.performDailyCheckIn(
          now: DateTime(2026, 2, d),
        );
      }
      await ToothRewards.equip(Headwear.crown, purchase: true);
      await ToothRewards.equip(SmileTheme.lagoon, purchase: true);
      await ToothRewards.claim(Trophy.welcome);
      await ToothRewards.buyTreat(Treat.apple);
      await ToothRewards.buyTreat(Treat.carrot);
      await ToothRewards.feed(Treat.carrot);
      await HivService.userBox.close();
      await settings.close();
      await openStore();
      expect(HivService.getUser()?.playerId, 'saved');
      final state = ToothRewards.read();
      expect(state.coins, 12);
      expect(state.plate, [Treat.apple]);
      expect(state.healthAt(DateTime.now()), 50);
      expect(state.hat, Headwear.crown);
      expect(state.theme, SmileTheme.lagoon);
      expect(state.owned, hasLength(2));
      expect(await ToothRewards.claim(Trophy.welcome), isFalse);
    },
  );

  test(
    'legacy no-hat selection becomes Original without losing purchases',
    () async {
      await settings.putAll({
        'totalRewards': 25,
        'toothStore': {
          'hat': 'plain',
          'owned': ['hat.crown'],
          'spent': 10,
        },
      });
      expect(ToothRewards.read().hat, Headwear.original);
      expect(await ToothRewards.equip(Headwear.crown), isTrue);
      expect(ToothRewards.read().coins, 15);
    },
  );

  test('new accessories have increasing prices and only charge once', () async {
    final items = Headwear.values.skip(Headwear.halo.index + 1);
    final total = items.fold<int>(0, (sum, item) => sum + item.price);
    await settings.put('totalRewards', total);
    var balance = total;
    var previous = Headwear.halo.price;
    for (final item in items) {
      expect(item.price, greaterThan(previous));
      previous = item.price;
      expect(await ToothRewards.equip(item), isFalse);
      expect(await ToothRewards.equip(item, purchase: true), isTrue);
      balance -= item.price;
      expect(ToothRewards.read().coins, balance);
      expect(ToothRewards.read().xp, total);
    }
    for (final item in items) {
      expect(await ToothRewards.equip(item), isTrue);
      expect(ToothRewards.read().coins, 0);
      expect(ToothRewards.read().hat, item);
    }
  });

  testWidgets(
    'an optional rewarded ad credits once and enables buying in place',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 568);
      addTearDown(t.view.reset);
      await localization.setLanguage('si');
      await t.pumpWidget(const MaterialApp(home: ToothShopScreen()));
      final shop = t.widget<FamilyBanner>(find.byType(FamilyBanner));
      final ad = _RewardAd();
      late RewardedAdLoadCallback request;
      shop.selection!.accessoryReward!.prepareForTest(
        allowed: () => true,
        load: (cb) async => request = cb,
      );
      final watch = find.byKey(const ValueKey('shop-accessory-reward'));
      final buy = find.byKey(const ValueKey('shop-confirm'));
      await tap(t, find.byKey(const ValueKey('shop-cap')));
      expect(watch, findsNothing);
      await tap(t, buy);
      await tap(t, find.byKey(const ValueKey('shop-crown')));
      expect(ad.shown, 0);
      expect(t.widget<FilledButton>(buy).onPressed, isNull);
      expect(t.widget<OutlinedButton>(watch).onPressed, isNull);
      final buyPosition = t.getCenter(buy);
      request.onAdLoaded(ad);
      await t.pump();
      expect(t.getCenter(buy), buyPosition);
      await tap(t, watch);
      expect(ad.shown, 1);
      expect(ToothRewards.read().coins, 0);
      ad.earn();
      ad.earn();
      ad.close();
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(ad.disposed, 1);
      expect(watch, findsNothing);
      expect(ToothRewards.read().coins, 10);
      expect(ToothRewards.read().xp, 0);
      expect(ToothRewards.read().hat, Headwear.cap);
      expect(t.widget<FilledButton>(buy).onPressed, isNotNull);
      await tap(t, buy);
      expect(ToothRewards.read().hat, Headwear.crown);
      expect(ToothRewards.read().coins, 0);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('closing early or changing profile never credits another user', (
    t,
  ) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpWidget(const MaterialApp(home: Scaffold()));
    final ctx = t.element(find.byType(Scaffold));
    final offer = AccessoryReward();
    addTearDown(offer.dispose);
    var allowed = true;
    var credits = 0;
    for (final change in [false, true]) {
      final ad = _RewardAd();
      offer.prepareForTest(
        allowed: () => allowed,
        load: (cb) async => cb.onAdLoaded(ad),
      );
      await offer.show(ctx, () => credits++);
      await offer.show(ctx, () => credits++);
      expect(ad.shown, 1);
      if (change) {
        allowed = false;
        ad.earn();
      }
      ad.close();
      expect(credits, 0);
      expect(ad.disposed, 1);
    }
  });

  testWidgets('failed load, late load and consent denial keep reward hidden', (
    t,
  ) async {
    final offer = AccessoryReward();
    final requests = <RewardedAdLoadCallback>[];
    var allowed = false;
    offer.prepareForTest(
      allowed: () => allowed,
      load: (cb) async => requests.add(cb),
    );
    expect(requests, isEmpty);
    allowed = true;
    await offer.preload();
    expect(requests, hasLength(1));
    await t.pump(const Duration(seconds: 61));
    final lateAd = _RewardAd();
    requests.first.onAdLoaded(lateAd);
    expect(lateAd.disposed, 1);
    expect(offer.ready, isFalse);
    await offer.preload();
    expect(requests, hasLength(1));
    await t.pump(const Duration(seconds: 30));
    await offer.preload();
    expect(requests, hasLength(2));
    offer.dispose();
    final disposedAd = _RewardAd();
    requests.last.onAdLoaded(disposedAd);
    expect(disposedAd.disposed, 1);
  });

  testWidgets('a locked accessory previews savings and cannot overspend', (
    t,
  ) async {
    await settings.put('totalRewards', 40);
    await localization.setLanguage('ta');
    await t.pumpWidget(const MaterialApp(home: ToothShopScreen()));
    await tap(t, find.byKey(const ValueKey('shop-dragon')));
    final slider = t.widget<LinearProgressIndicator>(
      find.byKey(const ValueKey('shop-savings')),
    );
    expect(slider.value, closeTo(40 / 500, .001));
    expect(
      t
          .widget<FilledButton>(find.byKey(const ValueKey('shop-confirm')))
          .onPressed,
      isNull,
    );
    expect(ToothRewards.read().coins, 40);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'compact shop previews, buys and reverts a theme, then claims a gift',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      await localization.setLanguage('si');
      await settings.putAll({
        'lastCheckInDate': DateTime.now().toIso8601String(),
        'strikeCount': 3,
        'totalRewards': 40,
        'lastCheckInReward': 20,
      });
      await tester.pumpWidget(const MaterialApp(home: ToothShopScreen()));
      final banner = find.byType(FamilyBanner);
      final originalSlot = tester.element(banner);
      expect(tester.widget<FamilyBanner>(banner).placement, AdPlacement.shop);
      Future<void> press(String key) => tap(tester, find.byKey(ValueKey(key)));
      final original = find.byKey(const ValueKey('shop-original'));
      final cap = find.byKey(const ValueKey('shop-cap'));
      expect(ToothRewards.read().stage, Growth.sparkle);
      for (final card in [original, cap]) {
        final outfit = tester.widget<ToothOutfit>(
          find.descendant(of: card, matching: find.byType(ToothOutfit)),
        );
        expect(outfit.showEvolutionStars, isFalse);
      }
      expect(tester.getTopLeft(original).dy, tester.getTopLeft(cap).dy);
      expect(
        tester.getTopLeft(original).dx,
        lessThan(tester.getTopLeft(cap).dx),
      );
      expect(ToothRewards.read().hat, Headwear.original);
      await press('shop-cap');
      await press('shop-confirm');
      expect(ToothRewards.read().hat, Headwear.cap);
      await press('shop-original');
      await press('shop-confirm');
      expect(ToothRewards.read().hat, Headwear.original);
      expect(ToothRewards.read().coins, 40);
      await press('shop-crown');
      expect(ToothRewards.read().coins, 40);
      await press('shop-confirm');
      expect(ToothRewards.read().hat, Headwear.crown);
      await press('pet_themes');
      expect(tester.element(banner), same(originalSlot));
      await press('shop-lagoon');
      await press('shop-confirm');
      expect(ToothRewards.read().theme, SmileTheme.lagoon);
      expect(ToothRewards.read().coins, 10);
      await press('shop-original');
      await press('shop-confirm');
      expect(ToothRewards.read().theme, SmileTheme.original);
      await press('pet_rewards');
      await press('claim-welcome');
      expect(tester.element(banner), same(originalSlot));
      expect(ToothRewards.read().coins, 15);
      expect(find.byKey(const ValueKey('claim-welcome')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
