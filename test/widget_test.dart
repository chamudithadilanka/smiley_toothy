import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smiley_toothy/main.dart';
import 'package:smiley_toothy/screens/splash_screen/dart/splash_screen.dart';

void main() {
  testWidgets('app boots into splash screen smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(SplashScreen), findsOneWidget);
  });
}
