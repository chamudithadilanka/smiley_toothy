import 'package:flutter/material.dart';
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
