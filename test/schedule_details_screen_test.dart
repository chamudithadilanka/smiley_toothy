import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/models/schedule_model.dart';
import 'package:smiley_toothy/screens/calender_screen/schedule_details_screen.dart';

void main() {
  testWidgets('starting brushing opens a full-screen step guide', (tester) async {
    final now = DateTime.now();
    final futureHour = now.hour == 23 ? 12 : now.hour + 1;
    final period = futureHour >= 12 ? 'PM' : 'AM';
    final displayHour = futureHour % 12 == 0 ? 12 : futureHour % 12;
    final displayMinute = now.minute.toString().padLeft(2, '0');

    final schedule = ScheduleModel(
      title: 'Morning',
      time: '$displayHour:$displayMinute $period',
      durationMinutes: 2,
      isEnabled: true,
      dateKey: AppUtils.dateKey(now),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ScheduleDetailsScreen(schedule: schedule),
      ),
    );

    await tester.ensureVisible(find.text('▶  Start Brushing'));
    await tester.pump();
    await tester.tap(find.text('▶  Start Brushing'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Step 1 of 8'), findsOneWidget);
    expect(find.text('Brush Guide'), findsOneWidget);
  });

  testWidgets('app pause and resume keeps brushing countdown stable', (tester) async {
    final now = DateTime.now();
    final futureHour = now.hour == 23 ? 12 : now.hour + 1;
    final period = futureHour >= 12 ? 'PM' : 'AM';
    final displayHour = futureHour % 12 == 0 ? 12 : futureHour % 12;
    final displayMinute = now.minute.toString().padLeft(2, '0');

    final schedule = ScheduleModel(
      title: 'Morning',
      time: '$displayHour:$displayMinute $period',
      durationMinutes: 2,
      isEnabled: true,
      dateKey: AppUtils.dateKey(now),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ScheduleDetailsScreen(schedule: schedule),
      ),
    );

    await tester.tap(find.text('▶  Start Brushing'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('10'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('10'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('10'), findsOneWidget);
  });
}
