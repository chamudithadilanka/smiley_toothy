import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:smiley_toothy/ads/family_banner.dart';

class _Ad extends Fake implements InterstitialAd {
  @override
  FullScreenContentCallback<InterstitialAd>? fullScreenContentCallback;
  int shows = 0;
  int disposals = 0;
  @override
  Future<void> show() async {
    shows++;
  }

  void close() {
    fullScreenContentCallback!.onAdShowedFullScreenContent!(this);
    fullScreenContentCallback!.onAdDismissedFullScreenContent!(this);
  }

  @override
  Future<void> dispose() async {
    disposals++;
  }
}

class _Failure extends Fake implements AdError {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    WidgetsBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  testWidgets(
    'a second ad is ready on the next eligible tap, not shown by the timer',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final context = tester.element(find.byType(Scaffold));
      final ads = <_Ad>[];
      final session = SelectionSession(
        frequency: SelectionFrequency(),
        allowed: () => true,
        now: tester.binding.clock.now,
        load: (callback) async {
          ads.add(_Ad());
          callback.onAdLoaded(ads.last);
        },
      );
      try {
        await session.preload();
        final first = session.onTap(context);
        first();
        first();
        expect(ads.single.shows, 1);
        ads.first.close();
        expect(ads.first.disposals, 1);
        expect(ads, hasLength(2));
        session.onTap(context)();
        expect(ads.last.disposals, 0);
        await tester.pump(const Duration(minutes: 2));
        expect(ads.last.shows, 0);
        session.onTap(context)();
        expect(ads[1].shows, 1);
        ads[1].close();
        expect(ads, hasLength(3));
        expect(ads.last.shows, 0);
      } finally {
        session.dispose();
      }
    },
  );

  testWidgets('show failure replaces the ad without consuming a display', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final context = tester.element(find.byType(Scaffold));
    final ads = <_Ad>[];
    final session = SelectionSession(
      frequency: SelectionFrequency(),
      allowed: () => true,
      load: (callback) async {
        ads.add(_Ad());
        callback.onAdLoaded(ads.last);
      },
    );
    try {
      await session.preload();
      session.onTap(context)();
      final failed = ads.single;
      failed.fullScreenContentCallback!.onAdFailedToShowFullScreenContent!(
        failed,
        _Failure(),
      );
      expect(failed.disposals, 1);
      expect(ads, hasLength(2));
      session.onTap(context)();
      expect(ads.last.shows, 1);
      ads.last.close();
    } finally {
      session.dispose();
    }
  });

  testWidgets('a stalled network request retries and ignores late ads', (
    tester,
  ) async {
    final requests = <InterstitialAdLoadCallback>[];
    final session = SelectionSession(
      frequency: SelectionFrequency(),
      allowed: () => true,
      load: (callback) async => requests.add(callback),
    );
    await session.preload();
    await tester.pump(const Duration(seconds: 90));
    expect(requests, hasLength(2));
    final late = _Ad();
    requests.first.onAdLoaded(late);
    expect(late.disposals, 1);
    final fresh = _Ad();
    requests.last.onAdLoaded(fresh);
    expect(fresh.shows, 0);
    await tester.pump(const Duration(minutes: 2));
    expect(requests, hasLength(2));
    session.dispose();
    expect(fresh.disposals, 1);
  });

  testWidgets('offline retry and late callbacks never launch or leak an ad', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final context = tester.element(find.byType(Scaffold));
    final requests = <InterstitialAdLoadCallback>[];
    final session = SelectionSession(
      frequency: SelectionFrequency(),
      allowed: () => true,
      load: (callback) async {
        requests.add(callback);
        if (requests.length == 1) throw StateError('offline');
      },
    );
    await session.preload();
    session.onTap(context)();
    await tester.pump(const Duration(seconds: 29));
    expect(requests, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    expect(requests, hasLength(2));
    final save = session.onTap(context);
    final ad = _Ad();
    requests.last.onAdLoaded(ad);
    save();
    expect(ad.shows, 0);
    await tester.pump(const Duration(minutes: 50));
    expect(ad.disposals, 1);
    expect(requests, hasLength(3));
    session.dispose();
    final lateAd = _Ad();
    requests.last.onAdLoaded(lateAd);
    expect(lateAd.disposals, 1);
    expect(lateAd.shows, 0);
  });
}
