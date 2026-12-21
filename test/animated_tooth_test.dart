import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/animated_tooth.dart';

void main() {
  Widget tooth({
    ToothStatus status = ToothStatus.normal,
    bool reducedMotion = false,
    VoidCallback? onTap,
  }) {
    return MediaQuery(
      data: MediaQueryData(disableAnimations: reducedMotion),
      child: Center(
        child: SizedBox.square(
          dimension: 220,
          child: AnimatedTooth(status: status, onTap: onTap ?? () {}),
        ),
      ),
    );
  }

  testWidgets('tooth floats in place and bounces when tapped', (tester) async {
    var taps = 0;
    await tester.pumpWidget(tooth(onTap: () => taps++));
    final target = find.byType(AnimatedTooth);
    final image = find.byType(Image);
    final center = tester.getCenter(target);
    await tester.pump(const Duration(seconds: 1));
    final floating = tester.getCenter(image);
    expect(floating.dy, lessThan(center.dy));
    await tester.tap(target);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(taps, 1);
    expect(tester.getCenter(image).dy, lessThan(floating.dy - 8));
    expect(tester.getCenter(target), center);
    await tester.pump(const Duration(milliseconds: 6880));
    expect(tester.getCenter(image).dy, closeTo(center.dy, 0.01));
  });

  testWidgets('all four faces crossfade and paint during a blink', (
    tester,
  ) async {
    for (final status in ToothStatus.values) {
      await tester.pumpWidget(tooth(status: status));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      if (status != ToothStatus.normal) {
        expect(find.byType(Image), findsNWidgets(2));
      }
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(Image), findsOneWidget);
      expect(
        tester.widget<Image>(find.byType(Image)).image,
        AssetImage(status.asset),
      );
      await tester.pump(const Duration(milliseconds: 1760));
      await tester.pump(const Duration(milliseconds: 5790));
    }
  });

  // Render just the facial details in asset coordinates, excluding the
  // floating transform. Neither sampled frame falls during a blink.
  Future<List<int>> sample(WidgetTester tester, Rect area, Size size) async {
    final paint = tester.widget<CustomPaint>(
      find
          .descendant(
            of: find.byType(Image),
            matching: find.byType(CustomPaint),
          )
          .last,
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..translate(-area.left, -area.top);
    paint.foregroundPainter!.paint(canvas, size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(area.width.ceil(), area.height.ceil());
    final data = await tester.runAsync(() => image.toByteData());
    image.dispose();
    picture.dispose();
    return data!.buffer.asUint8List();
  }

  testWidgets('both original happy hearts move without the floating trail', (
    tester,
  ) async {
    const status = ToothStatus.happy;
    const upper = Rect.fromLTRB(816, 320, 990, 490);
    const lower = Rect.fromLTRB(816, 510, 990, 680);
    Future<void> frame(double seconds) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: ToothFace(
            status: status,
            clock: AlwaysStoppedAnimation(seconds / 8),
          ),
        ),
      );
      await tester.runAsync(
        () => precacheImage(
          AssetImage(status.asset),
          tester.element(find.byType(ToothFace)),
        ),
      );
      await tester.pump();
    }

    await frame(0);
    final top = await sample(tester, upper, status.size);
    final bottom = await sample(tester, lower, status.size);
    expect(top.any((value) => value != 0), isTrue);
    expect(bottom.any((value) => value != 0), isTrue);
    await frame(0.5);
    expect(await sample(tester, upper, status.size), isNot(equals(top)));
    expect(await sample(tester, lower, status.size), isNot(equals(bottom)));
  });

  testWidgets('brows and mouth move independently of the floating tooth', (
    tester,
  ) async {
    for (final status in ToothStatus.values) {
      await tester.pumpWidget(tooth(status: status));
      await tester.runAsync(
        () => precacheImage(
          AssetImage(status.asset),
          tester.element(find.byType(AnimatedTooth)),
        ),
      );
      await tester.pump();
      final r = status.radius;
      final brow = Rect.fromCenter(
        center: status.leftEye - Offset(0, r * 1.6),
        width: r * 2,
        height: r * 1.2,
      );
      final mouth = Rect.fromCenter(
        center:
            Offset.lerp(status.leftEye, status.rightEye, 0.5)! +
            Offset(0, r * 2),
        width: r * 3,
        height: r * 1.6,
      );
      final initialBrow = await sample(tester, brow, status.size);
      final initialMouth = await sample(tester, mouth, status.size);
      await tester.pump(const Duration(milliseconds: 1500));
      expect(
        await sample(tester, brow, status.size),
        isNot(equals(initialBrow)),
        reason: status.name,
      );
      expect(
        await sample(tester, mouth, status.size),
        isNot(equals(initialMouth)),
        reason: status.name,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('happy taps give one light haptic per bounce, never on idle', (
    tester,
  ) async {
    final haptics = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(tooth(status: ToothStatus.happy));
    await tester.pump(const Duration(seconds: 4));
    expect(haptics, isEmpty);
    final target = find.byType(AnimatedTooth);
    await tester.tap(target);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    await tester.tap(target);
    await tester.pump(const Duration(milliseconds: 620));
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    await tester.pumpWidget(
      tooth(status: ToothStatus.happy, reducedMotion: true),
    );
    await tester.tap(target);
    await tester.pumpAndSettle();
    await tester.pumpWidget(tooth());
    await tester.tap(target);
    await tester.pump();
    expect(haptics, hasLength(1));
  });

  testWidgets('reduced motion stops animation and keeps taps working', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(tooth());
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(tooth(reducedMotion: true, onTap: () => taps++));
    await tester.tap(find.byType(AnimatedTooth));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(
      tester.getCenter(find.byType(Image)),
      tester.getCenter(find.byType(AnimatedTooth)),
    );
    await tester.pumpWidget(tooth());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
