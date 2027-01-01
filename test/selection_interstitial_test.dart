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

class _LoadFailure extends Fake implements LoadAdError {
  _LoadFailure(this.code);
  @override
  final int code;
  @override
  String get message => 'test error';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    WidgetsBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  testWidgets('a full-screen interstitial waits for a tap after 60 seconds', (
    tester,
  ) async {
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
      await tester.pump(const Duration(seconds: 59));
      session.onTap(context)();
      expect(ads.last.shows, 0);
      await tester.pump(const Duration(seconds: 1));
      expect(ads.last.shows, 0);
      session.onTap(context)();
      expect(ads[1].shows, 1);
      ads[1].close();
      expect(ads, hasLength(3));
      expect(ads.last.shows, 0);
    } finally {
      session.dispose();
    }
  });

  testWidgets('No Fill buffers a Google demo only for the next eligible tap', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final context = tester.element(find.byType(Scaffold));
    final primary = <InterstitialAdLoadCallback>[];
    final demo = <InterstitialAdLoadCallback>[];
    final session = SelectionSession(
      frequency: SelectionFrequency(),
      allowed: () => true,
      load: (cb) async => primary.add(cb),
      loadDemo: (cb) async => demo.add(cb),
    );
    try {
      await session.preload();
      primary.single.onAdFailedToLoad(_LoadFailure(3));
      final firstTap = session.onTap(context);
      final ad = _Ad();
      demo.single.onAdLoaded(ad);
      firstTap();
      expect(ad.shows, 0);
      session.onTap(context)();
      expect(ad.shows, 1);
      ad.close();
      expect(ad.disposals, 1);
      expect(primary, hasLength(2));
      primary.last.onAdFailedToLoad(_LoadFailure(3));
      demo.last.onAdFailedToLoad(_LoadFailure(3));
      expect(demo, hasLength(2));
      await tester.pump(const Duration(seconds: 30));
      expect(primary, hasLength(3));
      primary.last.onAdFailedToLoad(_LoadFailure(3));
      expect(demo, hasLength(2));
      await tester.pump(const Duration(seconds: 59));
      expect(primary, hasLength(3));
      await tester.pump(const Duration(seconds: 1));
      expect(primary, hasLength(4));
    } finally {
      session.dispose();
    }
  });

  testWidgets('no demo after disposal or when there is no demo loader', (
    tester,
  ) async {
    final primary = <InterstitialAdLoadCallback>[];
    final session = SelectionSession(
      frequency: SelectionFrequency(),
      allowed: () => true,
      load: (cb) async => primary.add(cb),
    );
    await session.preload();
    primary.single.onAdFailedToLoad(_LoadFailure(3));
    await tester.pump(const Duration(seconds: 29));
    expect(primary, hasLength(1));
    session.dispose();
    final demo = <InterstitialAdLoadCallback>[];
    final another = SelectionSession(
      frequency: SelectionFrequency(),
      allowed: () => true,
      load: (cb) async => primary.add(cb),
      loadDemo: (cb) async => demo.add(cb),
    );
    await another.preload();
    primary.last.onAdFailedToLoad(_LoadFailure(2));
    expect(demo, isEmpty);
    await tester.pump(const Duration(seconds: 30));
    another.dispose();
    primary.last.onAdFailedToLoad(_LoadFailure(3));
    expect(demo, isEmpty);
  });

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
