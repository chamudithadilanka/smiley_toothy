import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smiley_toothy/color_theme/profile_look.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/models/dental_health_model.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/screens/calender_screen/calender_screen.dart';
import 'package:smiley_toothy/screens/health_dashboard/health_dashboard_screen.dart';
import 'package:smiley_toothy/screens/home_screen/home_screen.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/tooth_shop_icon.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/tooth_water_bubble.dart';
import 'package:smiley_toothy/screens/shop/tooth_shop_screen.dart';
import 'package:smiley_toothy/screens/notification_screen/notification_screen.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/main_screen.dart';
import 'package:smiley_toothy/screens/nav_bar_with_main_screen/widgets/custom_bottum_nav_bar.dart';
import 'package:smiley_toothy/screens/profile_screen/profile_screen.dart';
import 'package:smiley_toothy/screens/register_screen/register_screen.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/service/player_store.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';

Future<void> openProfile(
  WidgetTester tester, {
  bool compact = false,
  bool reduce = false,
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
              textScaler: TextScaler.linear(compact ? 1.4 : 1),
              disableAnimations: reduce,
            ),
            child: child!,
          ),
      home: const ProfileScreen(),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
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

  testWidgets('the home bubble follows equipped themes without moving', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(365, 770);
    addTearDown(tester.view.reset);
    await settings.put(playerKey('totalRewards'), 150);
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    final ring = find.byType(ToothWaterBubble);
    final initial = tester.getRect(ring);
    Color tint() => tester.widget<ToothWaterBubble>(ring).tint;
    final original = tint();
    expect(original, ProfileLook.ocean.border);
    final colors = {original};
    for (final theme in SmileTheme.values.skip(1)) {
      expect(await ToothRewards.equip(theme, purchase: true), isTrue);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(colors.add(tint()), isTrue);
      expect(tester.getRect(ring), initial);
    }
    await ToothRewards.equip(SmileTheme.original);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tint(), original);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('replaying the guide returns to the same profile', (tester) async {
    await openProfile(tester, compact: true, reduce: true);
    await tap(tester, find.byKey(const ValueKey('replay-guide')));
    expect(find.text(localization.t('guide_return')), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tap(tester, find.byKey(const ValueKey('guide-next')));
    }
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(HivService.getUser()?.name, 'Amal');
    expect(find.byType(RegisterScreen), findsNothing);
  });

  testWidgets('edit validates input, saves once and updates the visible name', (
    tester,
  ) async {
    await openProfile(tester);
    await tap(tester, find.byTooltip('Edit profile'));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, '  ');
    await tester.enterText(fields.at(2), '0');
    await tap(tester, find.text('Save'));
    expect(find.text(localization.t('name_required')), findsOneWidget);
    expect(find.text(localization.t('valid_age')), findsOneWidget);
    expect(HivService.getUser()!.age, 26);
    await tester.enterText(fields.first, '  Sara ');
    await tester.enterText(fields.at(1), 'Perera');
    await tester.enterText(fields.at(2), '28');
    await tap(tester, find.byType(DropdownButtonFormField<String>));
    await tap(tester, find.text('Female').last);
    await tap(tester, find.text('Save'));
    expect(find.text('Sara Perera'), findsOneWidget);
    final user = HivService.getUser()!;
    expect(user.fullName, 'Sara Perera');
    expect(user.gender, 'Female');
    expect(
      tester.widget<ToothOutfit>(find.byType(ToothOutfit)).look,
      ProfileLook.blossom,
    );
    expect(user.age, 28);
    await tap(tester, find.byTooltip('Edit profile'));
    await tester.enterText(fields.first, 'Unsaved');
    await tap(tester, find.byTooltip('Cancel'));
    expect(HivService.getUser()!.name, 'Sara');
  });

  testWidgets(
    'avatar choices persist and external user changes refresh the header',
    (tester) async {
      await openProfile(tester);
      await tap(tester, find.bySemanticsLabel('Choose Your Avatar'));
      await tap(tester, find.byKey(const ValueKey('avatar-1')));
      expect(HivService.getAvatarIndex(), 1);
      expect(find.image(AssetImage(avatarAssetForIndex(1))), findsOneWidget);
      await HivService.saveUser(
        UserModel(name: 'Sara', lastName: 'Silva', age: 26, gender: 'Female'),
      );
      await tester.pump();
      expect(find.text('Sara Silva'), findsOneWidget);
    },
  );

  testWidgets('unstarted, expired, cancelled and renewed brush states', (
    tester,
  ) async {
    await openProfile(tester);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await tap(tester, find.text('Start tracking'));
    expect(find.text('90 days left'), findsOneWidget);
    await settings.put(
      'brushStartDate',
      DateTime.now().subtract(const Duration(days: 89)).toIso8601String(),
    );
    await tester.pump();
    expect(find.text('1 day left'), findsOneWidget);
    final old =
        DateTime.now().subtract(const Duration(days: 91)).toIso8601String();
    await settings.put('brushStartDate', old);
    await tester.pump();
    expect(find.text(localization.t('brush_due')), findsOneWidget);
    await tap(tester, find.text('New toothbrush'));
    await tap(tester, find.text('Cancel'));
    expect(settings.get('brushStartDate'), old);
    await tap(tester, find.text('New toothbrush'));
    await tap(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
    expect(HivService.brushDaysRemaining(), 90);
    expect(find.text('90 days left'), findsOneWidget);
  });

  testWidgets(
    'compact layout supports all languages, reduced motion and large text',
    (tester) async {
      await openProfile(tester, compact: true, reduce: true);
      await tester.pumpAndSettle();
      for (final lang in ['සිංහල', 'தமிழ்', 'English']) {
        await tap(tester, find.text(lang));
        expect(
          settings.get('app_language'),
          {'සිංහල': 'si', 'தமிழ்': 'ta', 'English': 'en'}[lang],
        );
        expect(find.text(localization.t('my_profile')), findsOneWidget);
        expect(find.text(localization.t('gender')), findsOneWidget);
        await tap(tester, find.byTooltip(localization.t('edit_profile')));
        await tap(tester, find.byTooltip(localization.t('cancel')));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('health panel opens dashboard and returns to profile', (
    tester,
  ) async {
    await openProfile(tester);
    await tap(tester, find.text('My Progress'));
    expect(find.byType(MyProgressScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets(
    'standalone profile goes back and survives invalid stored settings',
    (tester) async {
      await settings.put('brushStartDate', 42);
      await settings.put('avatarIndex', 'invalid');
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder:
                (context) => TextButton(
                  onPressed:
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      ),
                  child: const Text('Open profile'),
                ),
          ),
        ),
      );
      await tap(tester, find.text('Open profile'));
      expect(
        find.descendant(
          of: find.byType(ToothOutfit),
          matching: find.image(AssetImage(avatarAssetForIndex(0))),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('open-shop')),
          matching: find.byType(ToothShopIcon),
        ),
        findsOneWidget,
      );
      expect(find.text('Start tracking'), findsOneWidget);
      await tap(tester, find.byType(BackButton));
      expect(find.text('Open profile'), findsOneWidget);
    },
  );

  testWidgets(
    'logout only removes user after confirmation and clears navigation',
    (tester) async {
      const alarms = MethodChannel('smiley/brush_alarms');
      final messenger = tester.binding.defaultBinaryMessenger;
      final cancellations = <MethodCall>[];
      messenger.setMockMethodCallHandler(alarms, (call) async {
        if (call.method == 'replace') cancellations.add(call);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(alarms, null));
      await openProfile(tester);
      await tap(tester, find.text('Logout'));
      await tap(tester, find.text('Cancel'));
      expect(HivService.isRegistered(), isTrue);
      expect(cancellations, isEmpty);
      await tap(tester, find.text('Logout'));
      await tap(tester, find.widgetWithText(FilledButton, 'Logout'));
      expect(HivService.isRegistered(), isFalse);
      expect(cancellations.single.arguments, isNull);
      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(
        Navigator.canPop(tester.element(find.byType(RegisterScreen))),
        isFalse,
      );
    },
  );

  Future<void> openProfileTab(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 835);
    tester.view.padding = const FakeViewPadding(top: 40, bottom: 28);
    tester.view.viewPadding = const FakeViewPadding(top: 40, bottom: 28);
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    final today = now.toIso8601String().split('T').first;
    await settings.put('lastCheckInDate', now.toIso8601String());
    for (final title in ['Morning', 'Night']) {
      await settings.put('missed_shown_${title}_$today', true);
    }
    await tester.pumpWidget(const MaterialApp(home: MainScreenWithNavBar()));
    await tester.pump(const Duration(seconds: 2));
    await tap(tester, find.byIcon(Icons.person_outline_rounded));
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets(
    'changing the saved gender refreshes the avatar, home and navigation',
    (tester) async {
      await openProfileTab(tester);
      await HivService.saveAvatarIndex(4);
      await tap(tester, find.byIcon(Icons.home_rounded));
      for (final gender in ['Female', 'Male']) {
        final look =
            gender == 'Female' ? ProfileLook.blossom : ProfileLook.ocean;
        await HivService.saveUser(
          UserModel(name: 'Sam', lastName: 'Perera', age: 10, gender: gender),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final home = tester.widget<AnimatedContainer>(
          find.byKey(const ValueKey('home-background')),
        );
        expect((home.decoration as BoxDecoration).gradient, look.dashboard);
        final homeBase = look.dashboard.colors.last;
        final navSurface =
            find
                .descendant(
                  of: find.byType(CustomBottomNavBar),
                  matching: find.byType(DecoratedBox),
                )
                .first;
        final navFill =
            tester.widget<DecoratedBox>(navSurface).decoration as BoxDecoration;
        expect(navFill.gradient!.colors.last, homeBase);
        final roseCards = find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).gradient ==
                  ProfileLook.roseCard,
        );
        if (gender == 'Female') {
          expect(homeBase.r, greaterThan(homeBase.b));
          expect(roseCards, findsNWidgets(2));
        } else {
          expect(homeBase.b, greaterThan(homeBase.r));
          expect(roseCards, findsNothing);
        }
        final avatars =
            tester.widgetList<ToothOutfit>(find.byType(ToothOutfit)).toList();
        expect(avatars.map((a) => a.look), [look, look]);
        expect(avatars.first.asset, avatarAssetForIndex(4));
        expect(
          tester
              .widget<CustomBottomNavBar>(find.byType(CustomBottomNavBar))
              .look,
          look,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('Home stays fixed and fits above the navigation bar', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
    addTearDown(tester.view.reset);
    await settings.put('lastCheckInDate', DateTime.now().toIso8601String());
    await HivService.startNewBrush();
    for (final size in const [Size(320, 568), Size(390, 844), Size(740, 390)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          extendBody: true,
          body: const SafeArea(bottom: false, child: HomeScreen()),
          bottomNavigationBar: CustomBottomNavBar(
            selectedIndex: 0,
            onItemTapped: (_) {},
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(seconds: 1));
      final ring = find.byKey(const ValueKey('home-ring'));
      final reminders = find.byKey(const ValueKey('home-reminders'));
      final shop = find.byKey(const ValueKey('open-shop'));
      final navTop = tester.getTopLeft(find.byType(CustomBottomNavBar)).dy;
      expect(tester.getBottomRight(shop).dy, lessThan(navTop));
      expect(tester.getBottomRight(ring).dy, lessThan(navTop));
      expect(shop.hitTestable(), findsOneWidget);
      expect(find.descendant(of: find.byType(HomeScreen),
          matching: find.byType(Scrollable)), findsNothing);
      final position = tester.getTopLeft(ring);
      if (size.height > size.width) {
        expect(position.dy - tester.getBottomRight(reminders).dy, closeTo(35, .1));
      }
      await tester.dragFrom(tester.getCenter(ring), const Offset(0, -90));
      await tester.pump();
      expect(tester.getTopLeft(ring), position);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Home has a single shop card beside Daily Streak', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await settings.putAll({
      'lastCheckInDate': DateTime.now().toIso8601String(),
      'totalRewards': 40,
    });
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 700));
    final shop = find.byKey(const ValueKey('open-shop'));
    expect(shop, findsOneWidget);
    expect(find.descendant(of: shop, matching: find.byType(ToothShopIcon)), findsOneWidget);
    expect(find.text(localization.t('chat_tooth')), findsNothing);
    final title = find.text(localization.t('pet_shop'));
    final streak = find.text(localization.t('daily_strike'));
    expect(tester.getCenter(title).dx, greaterThan(tester.getCenter(streak).dx));
    expect(tester.getCenter(title).dy, closeTo(tester.getCenter(streak).dy, 3));
    expect(find.descendant(of: shop, matching: find.text('40')), findsOneWidget);
    await tap(tester, shop);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ToothShopScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'home bell uses the saved profile for the inbox and confirmation',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 835);
      addTearDown(tester.view.reset);
      final now = DateTime.now().toIso8601String();
      await settings.put('lastCheckInDate', now);
      final day = now.split('T').first;
      final slot = HivService.getSchedulesForDate(day).first;
      slot.isCompleted = true;
      await slot.save();
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pump(const Duration(seconds: 2));
      for (final gender in ['Female', 'Male']) {
        final look = ProfileLook.from(gender);
        await HivService.saveUser(
          UserModel(name: 'Sam', lastName: 'Perera', age: 10, gender: gender),
        );
        await tester.pump();
        await tap(tester, find.byIcon(Icons.notifications));
        final inbox = find.byType(NotificationDialogWidget);
        expect(tester.widget<NotificationDialogWidget>(inbox).look, look);
        final dialog = tester.widget<Dialog>(find.byType(Dialog));
        expect(
          dialog.backgroundColor,
          look.pink ? look.paper : const Color(0xfff3f7ff),
        );
        if (look.pink) {
          final view = tester.widget<TextButton>(
            find
                .ancestor(
                  of: find.text('View app').first,
                  matching: find.bySubtype<TextButton>(),
                )
                .first,
          );
          expect(view.style!.foregroundColor!.resolve({}), look.primary);
          await tap(tester, find.text('Clear all'));
          final confirm = tester.element(find.byType(AlertDialog));
          expect(Theme.of(confirm).colorScheme.primary, look.primary);
          await tap(tester, find.text('Cancel'));
        }
        Navigator.pop(tester.element(inbox));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Profile to Calendar keeps the header still and fades the bar', (
    tester,
  ) async {
    await openProfileTab(tester);
    final profile = find.byType(ProfileScreen);
    final calendar = find.byType(CalenderScreen, skipOffstage: false);
    final calendarState = tester.state(calendar);
    final profileState = tester.state(profile);
    final nav = find.byType(CustomBottomNavBar);
    Finder tab(IconData icon) =>
        find.descendant(of: nav, matching: find.byIcon(icon));
    Color backdrop() {
      final surface =
          find.descendant(of: nav, matching: find.byType(DecoratedBox)).first;
      final decoration =
          tester.widget<DecoratedBox>(surface).decoration as BoxDecoration;
      return decoration.gradient!.colors.last;
    }

    final initial = backdrop();
    await tap(tester, find.text('සිංහල'));
    final language = find.text('සිංහල');
    final before = tester.getTopLeft(language).dy;
    await tester.tap(tab(Icons.calendar_month_rounded));
    await tester.pump();
    expect(tester.getTopLeft(profile).dy, 0);
    expect(backdrop(), initial);
    await tester.pump(const Duration(milliseconds: 130));
    expect(tester.getTopLeft(profile).dy, 0);
    final middle = backdrop();
    expect(middle, isNot(initial));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(backdrop(), isNot(middle));
    expect(tester.state(calendar), same(calendarState));
    expect(find.text(localization.t('Schedule for today')), findsOneWidget);
    expect(profile, findsNothing);
    await tap(tester, tab(Icons.person_outline_rounded));
    expect(tester.state(profile), same(profileState));
    expect(backdrop(), initial);
    expect(tester.getTopLeft(language).dy, closeTo(before, 0.1));
  });

  testWidgets('changes made in the profile tab appear on Home', (tester) async {
    await openProfileTab(tester);
    expect(find.byType(BackButton), findsNothing);
    expect(tester.getTopLeft(find.byType(ProfileScreen)).dy, 0);
    expect(tester.getTopLeft(find.text('My Profile')).dy, greaterThan(40));
    await tap(tester, find.byTooltip('Edit profile'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextFormField).first, 'Dinu');
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    await tap(tester, find.text('Save'));
    await tester.pump(const Duration(seconds: 5));
    final nav = find.byType(CustomBottomNavBar);
    final calendar = find.descendant(
      of: nav,
      matching: find.byIcon(Icons.calendar_month_rounded),
    );
    expect(tester.getCenter(calendar).dx, closeTo(195, 1));
    final home = find.byIcon(Icons.home_rounded);
    expect(tester.getBottomLeft(home).dy, lessThan(835 - 28));
    await tester.ensureVisible(find.text('Logout'));
    await tester.pump();
    expect(
      tester.getBottomLeft(find.text('Logout')).dy,
      lessThanOrEqualTo(tester.getTopLeft(nav).dy),
    );
    await tap(tester, find.byIcon(Icons.home_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Dinu'), findsOneWidget);
  });

  testWidgets('no saved user does not show fictitious active status', (
    tester,
  ) async {
    await HivService.logout();
    await openProfile(tester);
    expect(find.text('No profile saved'), findsOneWidget);
    expect(find.text(localization.t('active')), findsNothing);
    await tap(tester, find.text(localization.t('create_account')));
    expect(find.byType(RegisterScreen), findsOneWidget);
  });
}
