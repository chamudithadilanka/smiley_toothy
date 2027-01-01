import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/screens/settings_screen/floating_toothy_setting.dart';

void main() {
  testWidgets(
    'older Android build can preview and dismiss the Flutter bubble',
    (t) async {
      const channel = MethodChannel('smiley/brush_alarms');
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw MissingPluginException('No implementation for ${call.method}');
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 568);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: FloatingToothySetting(accent: Colors.blue)),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text(localization.t('bubble_title')), findsOneWidget);
      expect(find.text(localization.t('bubble_update')), findsOneWidget);
      final preview = find.byKey(const ValueKey('preview-toothy'));
      final message = find.text(localization.t('bubble_0'));
      expect(preview, findsOneWidget);
      expect(
        t.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull,
      );
      await t.tap(preview);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(message, findsOneWidget);
      await t.tap(find.byTooltip(localization.t('dismiss')));
      await t.pump();
      expect(message, findsNothing);
      await t.tap(preview);
      await t.pump();
      expect(message, findsOneWidget);
      await t.pump(const Duration(seconds: 7));
      expect(message, findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'preview needs no access and only explicit opt-in enables floating reminders',
    (t) async {
      const channel = MethodChannel('smiley/brush_alarms');
      final messenger = t.binding.defaultBinaryMessenger;
      var allowed = false;
      var enabled = false;
      var requests = 0;
      final calls = <MethodCall>[];
      String status() =>
          !allowed
              ? 'permission'
              : enabled
              ? 'on'
              : 'off';
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'bubbleStatus':
            return status();
          case 'setBubble':
            enabled = allowed && call.arguments == true;
            return status();
          case 'bubblePermission':
            requests++;
            return null;
          case 'previewBubble':
            return null;
          default:
            fail('Unexpected change to system reminders');
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: FloatingToothySetting(accent: Colors.blue)),
        ),
      );
      await t.pumpAndSettle();
      final toggle = find.byKey(const ValueKey('floating-toothy'));
      bool isOn() => t.widget<SwitchListTile>(toggle).value;
      expect(isOn(), isFalse);
      await t.tap(find.byKey(const ValueKey('preview-toothy')));
      await t.pumpAndSettle();
      expect(calls.last.method, 'previewBubble');
      expect(calls.last.arguments['text'], localization.t('bubble_0'));
      expect(requests, 0);
      expect(enabled, isFalse);

      Future<void> returnFromSettings(bool grant) async {
        await t.tap(toggle);
        await t.pumpAndSettle();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        allowed = grant;
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
      }

      await returnFromSettings(false);
      expect(requests, 1);
      expect(isOn(), isFalse);
      await returnFromSettings(true);
      expect(requests, 2);
      expect(isOn(), isTrue);
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(isOn(), isFalse);
      expect(enabled, isFalse);
      expect(requests, 2);
    },
  );
}
