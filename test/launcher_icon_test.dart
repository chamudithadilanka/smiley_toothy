import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/service/launcher_icon.dart';
import 'package:smiley_toothy/service/tooth_care.dart';

void main() {
  setUpAll(() async {
    Hive.registerAdapter(UserModelAdapter());
    Hive.registerAdapter(ScheduleModelAdapter());
    await Hive.openBox<UserModel>('userBox', bytes: Uint8List(0));
    await Hive.openBox<ScheduleModel>('scheduleBox', bytes: Uint8List(0));
    await Hive.openBox('settingsBox', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);

  testWidgets('launcher follows the saved wash, plaque, sleep and profile', (
    tester,
  ) async {
    final icons = <String>[];
    late Map plan;
    DateTime transition(String key) =>
        DateTime.fromMillisecondsSinceEpoch(plan[key] as int);
    const channel = MethodChannel('smiley/brush_alarms');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'launcherIcon');
      plan = call.arguments as Map;
      icons.add(plan['mood'] as String);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    var now = DateTime(2027, 2, 3, 7);
    final sync = LauncherIconSync(now: () => now);
    addTearDown(sync.dispose);
    sync.start();
    expect(icons, ['normal']);
    await HivService.saveUser(
      UserModel(name: 'Sam', lastName: 'Silva', age: 20, gender: 'Male'),
    );
    await tester.pump();
    final slots = HivService.getSchedulesForDate(AppUtils.dateKey(now));
    final morning = slots.first, night = slots.last;
    morning.isCompleted = true;
    await morning.save();
    await tester.pump();
    expect(icons, ['normal', 'sad']);
    await ToothCare.wash(morning, at: now);
    await tester.pump();
    expect(icons.last, 'happy');
    expect(transition('normalAt'), now.add(const Duration(minutes: 91)));
    final sad = transition('sadAt');
    expect(
      ToothCare.today(at: sad).plaque,
      greaterThanOrEqualTo(ToothCare.sadThreshold),
    );
    expect(
      ToothCare.today(at: sad.subtract(const Duration(seconds: 1))).plaque,
      lessThan(ToothCare.sadThreshold),
    );

    now = DateTime(2027, 2, 3, 12);
    await sync.refresh();
    expect(icons.last, 'normal');
    now = DateTime(2027, 2, 3, 21);
    await sync.refresh();
    expect(icons.last, 'sad');
    night.isCompleted = true;
    await night.save();
    await ToothCare.wash(night, at: now);
    await tester.pump();
    expect(icons.last, 'happy');
    await ToothCare.setAsleep(night, true, at: now);
    await tester.pump();
    expect(icons.last, 'sleeping');
    expect(transition('sadAt'), DateTime(2027, 2, 4, 6));
    now = DateTime(2027, 2, 4, 2);
    await sync.refresh();
    expect(icons.last, 'sleeping');
    now = DateTime(2027, 2, 4, 7);
    await sync.refresh();
    expect(icons.last, 'sad');
    await HivService.logout();
    await tester.pump();
    expect(icons.last, 'normal');
    expect(plan, {'mood': 'normal'});
  });
}
