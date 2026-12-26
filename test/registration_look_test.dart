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
    await HivService.saveUser(
      UserModel(name: 'Amal', lastName: 'Fernando', age: 26, gender: 'Male'),
    );
  });

  testWidgets(
    'registration previews both looks and applies the final choice on save',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
      await tester.pump(const Duration(seconds: 1));
      await tap(tester, find.byType(CustomButtonRegister));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 500));
      for (final entry
          in {
            'Male': ProfileLook.ocean,
            'Female': ProfileLook.blossom,
          }.entries) {
        await tap(tester, find.byType(DropdownButtonFormField<String>));
        await tap(tester, find.text(entry.key).last);
        final avatar = tester.widget<ToothOutfit>(find.byType(ToothOutfit));
        expect(avatar.look, entry.value);
        expect(avatar.asset, avatarAssetForIndex(0));
        expect(HivService.getUser()!.gender, 'Male');
      }
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'Sara');
      await tester.enterText(fields.at(1), 'Silva');
      await tester.enterText(fields.at(2), '12');
      await settings.put('lastCheckInDate', DateTime.now().toIso8601String());
      await tap(tester, find.byType(CustomButtonRegister));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(HivService.getUser()!.gender, 'Female');
      expect(find.byType(MainScreenWithNavBar), findsOneWidget);
      expect(
        tester.widget<CustomBottomNavBar>(find.byType(CustomBottomNavBar)).look,
        ProfileLook.blossom,
      );
    },
  );
}
