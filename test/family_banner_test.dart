import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:smiley_toothy/ads/family_banner.dart';

void main() {
  const umpChannel = 'plugins.flutter.io/google_mobile_ads/ump';
  testWidgets(
    'missing native UMP reaches the caller without an unhandled error',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      // A null reply is Android's response for an unregistered method.
      messenger.setMockMessageHandler(umpChannel, (_) async => null);
      addTearDown(() => messenger.setMockMessageHandler(umpChannel, null));
      await expectLater(
        refreshAdConsent(
          ConsentInformation.instance,
          AdAudience.child.consentParameters,
        ),
        throwsA(isA<MissingPluginException>()),
      );
    },
  );

  testWidgets('successful UMP callback completes the consent refresh', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMessageHandler(
      umpChannel,
      (_) async => const StandardMethodCodec().encodeSuccessEnvelope(null),
    );
    addTearDown(() => messenger.setMockMessageHandler(umpChannel, null));
    expect(
      await refreshAdConsent(
        ConsentInformation.instance,
        AdAudience.adult.consentParameters,
      ),
      isTrue,
    );
  });

  test('compact screens prioritize game controls over banners', () {
    for (final placement in AdPlacement.values) {
      expect(placement.fits(const Size(319, 840)), isFalse);
      expect(placement.fits(const Size(740, 390)), isFalse);
      expect(placement.fits(const Size(360, 800)), isTrue);
    }
    for (final placement in [
      AdPlacement.fridge,
      AdPlacement.toothpaste,
      AdPlacement.sheets,
    ]) {
      expect(placement.fits(const Size(320, 568)), isFalse);
    }
    expect(AdPlacement.shop.fits(const Size(320, 568)), isTrue);
    expect(AdPlacement.streak.fits(const Size(320, 568)), isTrue);
  });

  test('missing or out-of-range ages have no ad audience', () {
    for (final age in [null, -1, 0, 121]) {
      expect(AdAudience.fromAge(age), isNull);
    }
  });

  test('children and teens receive child treatment, including at age 13', () {
    for (final age in [1, 6, 12, 13, 16, 17]) {
      final audience = AdAudience.fromAge(age)!;
      expect(audience, age < 13 ? AdAudience.child : AdAudience.teen);
      expect(
        audience.configuration.ageRestrictedTreatment,
        AgeRestrictedTreatment.child,
      );
      expect(audience.consentParameters.tagForUnderAgeOfConsent, isTrue);
    }
  });

  test('adult profiles are eligible for the consent flow', () {
    for (final age in [18, 30, 120]) {
      final audience = AdAudience.fromAge(age)!;
      expect(audience, AdAudience.adult);
      expect(
        audience.configuration.ageRestrictedTreatment,
        AgeRestrictedTreatment.unspecified,
      );
      expect(audience.consentParameters.tagForUnderAgeOfConsent, isFalse);
    }
  });

  test('all audiences get only G-rated non-personalized requests', () {
    for (final audience in AdAudience.values) {
      expect(audience.configuration.maxAdContentRating, MaxAdContentRating.g);
    }
    expect(familyAdRequest.nonPersonalizedAds, isTrue);
    expect(familyAdRequest.keywords, isNull);
    expect(familyAdRequest.contentUrl, isNull);
  });

  const app = 'ca-app-pub-1111111111111111~1111111111';
  const unit = 'ca-app-pub-1111111111111111/2222222222';
  const demo = 'ca-app-pub-3940256099942544/6300978111';
  test('under 13 uses only family interstitials in the shop and pickers', () {
    const familyFull = 'ca-app-pub-1111111111111111/5555555555';
    for (final age in [1, 8, 12]) {
      final audience = AdAudience.fromAge(age)!;
      for (final release in [false, true]) {
        final units = fullScreenUnitsFor(
          audience,
          release: release,
          appId: app,
          bannerId: unit,
          interstitialId: 'ca-app-pub-1111111111111111/3333333333',
          rewardedId: 'ca-app-pub-1111111111111111/4444444444',
          familyInterstitialId: familyFull,
          familyRewardedId: 'ca-app-pub-1111111111111111/6666666666',
        );
        expect(
          units.interstitial,
          release ? familyFull : 'ca-app-pub-3940256099942544/1033173712',
        );
        expect(units.rewarded, isNull);
        for (final placement in [
          AdPlacement.shop,
          AdPlacement.fridge,
          AdPlacement.toothpaste,
          AdPlacement.sheets,
        ]) {
          final hasFullScreen =
              units.interstitial != null ||
              (placement == AdPlacement.shop && units.rewarded != null);
          expect(
            placement.showsBanner(
              const Size(360, 800),
              audience,
              hasFullScreen: hasFullScreen,
            ),
            isFalse,
            reason: '$age / $placement',
          );
          expect(
            placement.showsBanner(
              const Size(360, 800),
              audience,
              hasFullScreen: false,
            ),
            isTrue,
          );
          expect(
            placement.showsBanner(
              const Size(300, 800),
              audience,
              hasFullScreen: hasFullScreen,
            ),
            isFalse,
          );
        }
        for (final placement in [AdPlacement.history, AdPlacement.streak]) {
          expect(
            placement.showsBanner(
              const Size(360, 800),
              audience,
              hasFullScreen: false,
            ),
            isTrue,
          );
        }
      }
    }
  });

  test('full-screen test units cover teens and adults, never unknown ages', () {
    for (final age in [13, 17, 18, 120]) {
      final audience = AdAudience.fromAge(age)!;
      final units = fullScreenUnitsFor(audience, release: false);
      expect(units.interstitial, 'ca-app-pub-3940256099942544/1033173712');
      expect(units.rewarded, 'ca-app-pub-3940256099942544/5224354917');
      expect(audience.allowsBanner(hasFullScreen: true), age >= 18);
      expect(audience.allowsBanner(hasFullScreen: false), isTrue);
    }
    for (final age in [null, 0, -1, 121]) {
      expect(fullScreenUnitsFor(AdAudience.fromAge(age), release: false), (
        interstitial: null,
        rewarded: null,
      ));
    }
  });

  test(
    'release family formats are independent and never inherit adult units',
    () {
      const full = 'ca-app-pub-1111111111111111/3333333333';
      const reward = 'ca-app-pub-1111111111111111/4444444444';
      const familyFull = 'ca-app-pub-1111111111111111/5555555555';
      const familyReward = 'ca-app-pub-1111111111111111/6666666666';
      FullScreenUnits resolve(int age, {String video = '', String ad = ''}) =>
          fullScreenUnitsFor(
            AdAudience.fromAge(age),
            release: true,
            appId: app,
            bannerId: unit,
            interstitialId: full,
            rewardedId: reward,
            familyInterstitialId: ad,
            familyRewardedId: video,
          );
      for (final id in [
        '',
        unit,
        full,
        reward,
        familyReward,
        demo,
        familyFull.replaceFirst('1111', '8888'),
      ]) {
        expect(resolve(12, ad: id, video: familyReward), (
          interstitial: null,
          rewarded: null,
        ));
      }
      for (final age in [13, 17]) {
        expect(resolve(age), (interstitial: null, rewarded: null));
        expect(resolve(age, video: familyReward), (
          interstitial: null,
          rewarded: familyReward,
        ));
        expect(resolve(age, ad: familyFull), (
          interstitial: familyFull,
          rewarded: null,
        ));
        expect(resolve(age, ad: familyFull, video: familyReward), (
          interstitial: familyFull,
          rewarded: familyReward,
        ));
        expect(resolve(age, ad: unit, video: demo), (
          interstitial: null,
          rewarded: null,
        ));
      }
      expect(resolve(18, ad: familyFull, video: familyReward), (
        interstitial: full,
        rewarded: reward,
      ));
      expect(resolve(0, ad: familyFull, video: familyReward), (
        interstitial: null,
        rewarded: null,
      ));
    },
  );

  test('rewarded ads require a separate live unit from the same publisher', () {
    const full = 'ca-app-pub-1111111111111111/3333333333';
    const reward = 'ca-app-pub-1111111111111111/4444444444';
    String? resolve(String id, {bool release = true}) => accessoryRewardUnitId(
      release: release,
      appId: app,
      bannerId: unit,
      interstitialId: full,
      rewardedId: id,
    );
    expect(
      resolve('', release: false),
      'ca-app-pub-3940256099942544/5224354917',
    );
    for (final id in [
      '',
      unit,
      full,
      demo,
      reward.replaceFirst('1111', '8888'),
    ]) {
      expect(resolve(id), isNull);
    }
    expect(resolve(reward), reward);
  });
  test(
    'interstitials use a separate Google test unit and validate live IDs',
    () {
      String? resolve(String id, {bool release = true}) => selectionUnitId(
        release: release,
        appId: app,
        bannerId: unit,
        interstitialId: id,
      );
      const full = 'ca-app-pub-1111111111111111/3333333333';
      expect(
        resolve(full, release: false),
        'ca-app-pub-3940256099942544/1033173712',
      );
      expect(resolve(''), isNull);
      expect(resolve(unit), isNull);
      expect(resolve(demo), isNull);
      expect(resolve(full.replaceFirst('1111', '8888')), isNull);
      expect(resolve(full), full);
    },
  );

  test('all age groups share the same 60-second interstitial interval', () {
    final gate = SelectionFrequency();
    final start = DateTime(2026, 12, 30);
    final next = start.add(const Duration(seconds: 60));
    expect(gate.eligible(start), isTrue);
    gate.displayed(start);
    expect(gate.eligible(next), isFalse);
    gate.completedWithoutAd();
    expect(
      gate.eligible(next.subtract(const Duration(milliseconds: 1))),
      isFalse,
    );
    expect(gate.eligible(next), isTrue);
    gate.displayed(next);
    expect(gate.eligible(next.add(const Duration(minutes: 2))), isFalse);
  });

  test('non-release builds force the Google test banner', () {
    expect(androidBannerId(release: false, appId: app, bannerId: unit), demo);
  });

  test('release needs both non-demo IDs from the same publisher', () {
    String? resolve(String id, String banner) =>
        androidBannerId(release: true, appId: id, bannerId: banner);
    expect(resolve('', ''), isNull);
    expect(resolve(app, ''), isNull);
    expect(resolve('', unit), isNull);
    expect(resolve(app, app), isNull);
    expect(resolve(app, unit.substring(1)), isNull);
    expect(resolve(app, unit.replaceFirst('1111', '3333')), isNull);
    expect(resolve('ca-app-pub-3940256099942544~3347511713', demo), isNull);
    expect(resolve(app, unit), unit);
  });
}
