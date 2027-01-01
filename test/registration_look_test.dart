import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'package:smiley_toothy/screens/register_screen/widget/custom_button.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/dental_health_model.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/main_screen.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/home_tour.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/widgets/custom_bottum_nav_bar.dart';
import 'package:smiley_toothy/screens/register_screen/register_screen.dart';
import 'package:smiley_toothy/service/hive_service.dart';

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
    settings = await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  setUp(() async {
    await settings.clear();
    localization.init();
    await HivService.userBox.clear();
    await HivService.scheduleBox.clear();
  });

  testWidgets('nickname and age are enough for a classic profile', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, '  Pip  ');
    await tester.enterText(fields.at(2), '10');
    await tap(tester, find.byType(CustomButtonRegister));
    expect(find.text(localization.t('choose_avatar')), findsOneWidget);
    await tap(tester, find.byType(CustomButtonRegister));
    final user = HivService.getUser()!;
    expect(user.fullName, 'Pip');
    expect(user.lastName, isEmpty);
    expect(user.age, 10);
    expect(ProfileLook.from(user.gender), ProfileLook.classic);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'compact Sinhala registration validates age and saves a male avatar',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await localization.setLanguage('si');
      await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'Amal');
      await tester.enterText(fields.at(1), 'Perera');
      await tester.enterText(fields.at(2), '0');
      await tap(tester, find.byType(DropdownButtonFormField<String>));
      await tap(tester, find.text(localization.t('male')).last);
      await tap(tester, find.byType(CustomButtonRegister));
      expect(find.text(localization.t('valid_age')), findsOneWidget);
      await tester.enterText(fields.at(2), '23');
      await tap(tester, find.byType(CustomButtonRegister));
      expect(find.text(localization.t('choose_avatar')), findsOneWidget);
      await tap(tester, find.byKey(const ValueKey('avatar-6')));
      await tap(tester, find.byIcon(Icons.arrow_back_rounded));
      expect(
        tester.widget<TextFormField>(fields.first).controller!.text,
        'Amal',
      );
      await tap(tester, find.byType(CustomButtonRegister));
      expect(find.text(localization.t('avatar_hello')), findsOneWidget);
      await settings.put('lastCheckInDate', DateTime.now().toIso8601String());
      await tap(tester, find.byType(CustomButtonRegister));
      await tester.pump(const Duration(seconds: 1));
      expect(HivService.getUser()!.gender, 'Male');
      expect(HivService.getAvatarIndex(), 6);
      expect(
        tester.widget<CustomBottomNavBar>(find.byType(CustomBottomNavBar)).look,
        ProfileLook.ocean,
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(HomeTour), findsOneWidget);
      // Taps through the spotlight must not launch the game.
      await tester.tapAt(
        tester.getCenter(find.byKey(const ValueKey('home-ring'))),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(localization.t('tour_toothy')), findsOneWidget);
      tester.view.physicalSize = const Size(568, 320);
      await tester.pump();
      await tester.pump();
      await tap(tester, find.byKey(const ValueKey('tour-next')));
      expect(find.text(localization.t('tour_menu')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(localization.t('tour_toothy')), findsOneWidget);
      tester.view.physicalSize = const Size(320, 568);
      await tester.pump();
      await tester.pump();
      await tap(tester, find.byKey(const ValueKey('tour-skip')));
      expect(HivService.homeTourPending, isFalse);
      expect(find.byType(HomeTour), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const MaterialApp(home: MainScreenWithNavBar()));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(HomeTour), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'details precede the picker and back keeps the draft until confirmation',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 40);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
      await tester.pump(const Duration(seconds: 1));
      final language = find.byIcon(Icons.language_rounded);
      final headerY = tester.getCenter(language).dy;
      expect(headerY, inInclusiveRange(60, 76));
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(3));
      await tap(tester, find.byType(CustomButtonRegister));
      expect(find.text(localization.t('fill_fields')), findsOneWidget);
      expect(find.byKey(const ValueKey('avatar-0')), findsNothing);
      await tester.enterText(fields.first, 'Sara');
      await tester.enterText(fields.at(1), 'Silva');
      await tester.enterText(fields.at(2), '12');
      for (final entry
          in {
            'Male': ProfileLook.ocean,
            'Female': ProfileLook.blossom,
          }.entries) {
        await tap(tester, find.byType(DropdownButtonFormField<String>));
        await tap(tester, find.text(entry.key).last);
        await tester.pump(const Duration(milliseconds: 500));
        final avatar = tester.widget<ToothOutfit>(find.byType(ToothOutfit));
        expect(avatar.look, entry.value);
        await tap(tester, find.byType(CustomButtonRegister));
        expect(fields, findsNothing);
        expect(tester.getCenter(language).dy, closeTo(headerY, 3));
        expect(find.text(localization.t('choose_avatar')), findsOneWidget);
        final options = tester.widgetList<ToothOutfit>(
          find.byType(ToothOutfit),
        );
        expect(options, hasLength(kAvatarOptions.length + 1));
        expect(options.every((item) => item.look == entry.value), isTrue);
        await tap(tester, find.byKey(const ValueKey('avatar-4')));
        expect(find.text(localization.t('avatar_lovely')), findsOneWidget);
        expect(HivService.isRegistered(), isFalse);
        if (entry.key == 'Male') {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(
            tester.widget<TextFormField>(fields.first).controller!.text,
            'Sara',
          );
          expect(
            tester.widget<TextFormField>(fields.at(2)).controller!.text,
            '12',
          );
        }
      }
      await settings.put('lastCheckInDate', DateTime.now().toIso8601String());
      await tap(tester, find.byType(CustomButtonRegister));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(HivService.getUser()!.gender, 'Female');
      expect(HivService.getAvatarIndex(), 4);
      expect(find.image(AssetImage(avatarAssetForIndex(4))), findsWidgets);
      expect(find.byType(MainScreenWithNavBar), findsOneWidget);
      expect(
        tester.widget<CustomBottomNavBar>(find.byType(CustomBottomNavBar)).look,
        ProfileLook.blossom,
      );
      expect(HivService.homeTourPending, isTrue);
      final next = find.byKey(const ValueKey('tour-next'));
      await tap(tester, next);
      expect(find.text(localization.t('tour_menu')), findsOneWidget);
      await tap(tester, find.byKey(const ValueKey('tour-back')));
      expect(find.text(localization.t('tour_toothy')), findsOneWidget);
      for (final tip in HomeTip.values) {
        expect(find.text(localization.t('tour_${tip.name}')), findsOneWidget);
        expect(HivService.homeTourPending, isTrue);
        await tap(tester, next);
      }
      expect(find.byType(HomeTour), findsNothing);
      expect(HivService.homeTourPending, isFalse);
      await HivService.queueFirstHomeTour();
      expect(HivService.homeTourPending, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
