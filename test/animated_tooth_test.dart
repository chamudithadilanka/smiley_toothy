import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smiley_toothy/custom_widgets/tooth_outfit.dart';
import 'package:smiley_toothy/service/tooth_rewards.dart';
import 'package:smiley_toothy/screens/home_screen/widgets/animated_tooth.dart';

void main() {
  test('dashboard and game teeth each occupy about half the phone width', () {
    final home = .63 * ToothFrame.dashboard.height;
    final game = 298 / 400 * ToothFrame.game.height;
    expect(home, closeTo(.5, .01));
    expect(game, closeTo(home, .005));
  });

  testWidgets('the pet stays centred and the same height across moods and hats', (
    tester,
  ) async {
    // Measure the enamel rather than the space occupied by hearts and headwear.
    const bodies = {
      ToothStatus.normal: Rect.fromLTRB(38, 30, 192, 197),
      ToothStatus.happy: Rect.fromLTRB(36, 44, 180, 201),
      ToothStatus.sad: Rect.fromLTRB(36, 26, 190, 199),
      ToothStatus.crash: Rect.fromLTRB(45, 47, 173, 201),
    };
    for (final frame in ToothFrame.values) {
      final side = frame == ToothFrame.dashboard ? 226.8 : 298.0;
      for (final hat in Headwear.values) {
        for (final entry in bodies.entries) {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Center(
                child: SizedBox.square(
                  dimension: side,
                  child: PetStyle(
                    hat: hat,
                    stage: Growth.seed,
                    child: AnimatedTooth(
                      status: entry.key,
                      frame: frame,
                      onTap: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          final image = tester.getRect(find.byType(Image));
          final bounds = tester.getRect(find.byType(AnimatedTooth));
          final unit = image.width / 230;
          final centre = image.topLeft + entry.value.center * unit;
          expect(centre.dx, closeTo(bounds.center.dx, .01));
          expect(centre.dy, closeTo(bounds.top + side * frame.centerY, .01));
          expect(entry.value.height * unit, closeTo(side * frame.height, .01));
        }
      }
    }
  });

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

  testWidgets('happy enamel and hat stay still through heartbeats and taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: Center(
          child: SizedBox.square(
            dimension: 228,
            child: PetStyle(
              hat: Headwear.cap,
              stage: Growth.seed,
              child: AnimatedTooth(
                frame: ToothFrame.dashboard,
                status: ToothStatus.happy,
                onTap: () => taps++,
              ),
            ),
          ),
        ),
      ),
    );
    final outfit = find.byType(ToothOutfit);
    final bounds = tester.getRect(outfit);
    for (final delay in [200, 110, 270, 500]) {
      await tester.pump(Duration(milliseconds: delay));
      expect(tester.getRect(outfit), bounds);
    }
    await tester.tap(find.byType(AnimatedTooth));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.getRect(outfit), bounds);
    expect(taps, 1);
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
  // floating transform.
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

  testWidgets('lovely tooth animates both hearts and eases into a smile', (
    tester,
  ) async {
    const status = ToothStatus.happy;
    expect(status.asset, 'assets/image/lovly_tooth.png');
    const upper = Rect.fromLTRB(855, 120, 990, 300);
    const lower = Rect.fromLTRB(858, 335, 990, 485);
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
    // The exposed cheek must stay solid and smoothly shaded across the
    // former horizontal cut below the animated heart.
    const cheek = Rect.fromLTRB(798, 475, 827, 485);
    final pixels = await sample(tester, cheek, status.size);
    final stride = cheek.width.toInt() * 4;
    for (var i = stride; i < pixels.length; i += 4) {
      expect(pixels[i + 3], 255);
      expect((pixels[i] - pixels[i - stride]).abs(), lessThan(7));
    }
    expect(top.any((value) => value != 0), isTrue);
    expect(bottom.any((value) => value != 0), isTrue);
    await frame(0.5);
    expect(await sample(tester, upper, status.size), isNot(equals(top)));
    expect(await sample(tester, lower, status.size), isNot(equals(bottom)));

    // Measure the average height of the lips, mouth and tongue in the
    // centre of the smile. The enamel has a much brighter green channel.
    Future<double> mouthHeight(double seconds) async {
      await frame(seconds);
      const area = Rect.fromLTRB(489, 531, 521, 656);
      final rgba = await sample(tester, area, status.size);
      var filled = 0;
      for (var i = 1; i < rgba.length; i += 4) {
        if (rgba[i] < 185) filled++;
      }
      return filled / area.width;
    }

    final rest = await mouthHeight(0);
    final halfway = await mouthHeight(1.4);
    final open = await mouthHeight(2.2);
    expect(rest, lessThan(25));
    expect(halfway, inExclusiveRange(rest + 5, open - 5));
    expect(open, greaterThan(55));
    expect(await mouthHeight(4), closeTo(rest, 1));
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
