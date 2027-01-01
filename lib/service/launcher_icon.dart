import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../screens/tooth_care/care_builder.dart';
import 'hive_service.dart';
import 'tooth_care.dart';

/// Match the launcher to the dashboard without writing to the brushing record.
class LauncherIconSync {
  LauncherIconSync({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  static const _channel = MethodChannel('smiley/brush_alarms');
  late final _profile = HivService.userBox.listenable(keys: ['currentUser']);
  Listenable? _care;
  AppLifecycleListener? _lifecycle;
  Map<String, Object>? _last;

  void start() {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        !Hive.isBoxOpen('userBox')) {
      return;
    }
    _profile.addListener(_bindProfile);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // A native alarm can have updated the icon while Flutter was paused.
        _last = null;
        refresh();
      },
      onHide: refresh,
    );
    _bindProfile();
  }

  void _bindProfile() {
    _care?.removeListener(refresh);
    _care = HivService.isRegistered() ? ToothCare.changes : null;
    _care?.addListener(refresh);
    refresh();
  }

  Future<void> refresh() async {
    final now = _now();
    final care = HivService.isRegistered() ? ToothCare.today(at: now) : null;
    final name =
        care?.asleep == true ? 'sleeping' : care?.mood.name ?? 'normal';
    final plan = <String, Object>{'mood': name};
    final sadAt = care?.sadAt;
    if (sadAt != null && sadAt.isAfter(now)) {
      final normalAt = care?.normalAt;
      if (normalAt != null && normalAt.isBefore(sadAt)) {
        plan['normalAt'] = normalAt.millisecondsSinceEpoch;
      }
      plan['sadAt'] = sadAt.millisecondsSinceEpoch;
    }
    if (mapEquals(_last, plan)) return;
    _last = plan;
    try {
      final changed = await _channel.invokeMethod<bool>('launcherIcon', plan);
      if (changed != true && _last == plan) _last = null;
    } on MissingPluginException {
      // An older APK may still be running after hot reload.
      _last = null;
    } on PlatformException catch (error) {
      _last = null;
      debugPrint('Could not update launcher icon: $error');
    }
  }

  void dispose() {
    if (_lifecycle == null) return;
    _lifecycle!.dispose();
    _profile.removeListener(_bindProfile);
    _care?.removeListener(refresh);
  }
}
