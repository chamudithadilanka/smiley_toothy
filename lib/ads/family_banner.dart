import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../l10n/localization_service.dart';
import '../service/hive_service.dart';

part 'selection_interstitial.dart';
part 'accessory_reward.dart';

/// The age field is blank at registration, with no suggested or preferred age.
/// Use stricter child treatment for all minors, including teens. Do not pass
/// exact ages, profile fields, brushing data or reward information to ads.
enum AdAudience {
  child,
  teen,
  adult;

  static AdAudience? fromAge(int? age) {
    if (age == null || age < 1 || age > 120) return null;
    if (age < 13) return child;
    return age < 18 ? teen : adult;
  }

  RequestConfiguration get configuration => RequestConfiguration(
    ageRestrictedTreatment:
        this != adult
            ? AgeRestrictedTreatment.child
            : AgeRestrictedTreatment.unspecified,
    maxAdContentRating: MaxAdContentRating.g,
  );

  ConsentRequestParameters get consentParameters =>
      ConsentRequestParameters(tagForUnderAgeOfConsent: this != adult);

  // Use only one ad placement per screen for child-directed requests.
  bool allowsBanner({required bool hasFullScreen}) =>
      this == adult || !hasFullScreen;
}

const familyAdRequest = AdRequest(nonPersonalizedAds: true);

// The UMP plugin uses async void and only forwards PlatformException to its
// failure callback. Forward other channel errors to the caller's awaited Future.
Future<bool> refreshAdConsent(
  ConsentInformation consent,
  ConsentRequestParameters parameters,
) {
  final result = Completer<bool>();
  runZonedGuarded(
    () => consent.requestConsentInfoUpdate(
      parameters,
      () => result.complete(true),
      (error) {
        if (kDebugMode) {
          debugPrint('[AdMob] consent refresh failed (${error.errorCode})');
        }
        result.complete(false);
      },
    ),
    (error, stack) {
      if (!result.isCompleted) result.completeError(error, stack);
    },
  );
  return result.future.timeout(
    const Duration(seconds: 15),
    onTimeout: () => false,
  );
}

/// Dev builds use only Google's fixed-size test banner. A release with missing,
/// mismatched or demo IDs stays ad-free.
String? androidBannerId({
  required bool release,
  required String appId,
  required String bannerId,
}) {
  if (!release) return 'ca-app-pub-3940256099942544/6300978111';
  final publisher = RegExp(
    r'^ca-app-pub-([0-9]{16})~[0-9]{10}$',
  ).firstMatch(appId)?.group(1);
  if (publisher == null || publisher == '3940256099942544') return null;
  final unit = RegExp(
    r'^ca-app-pub-([0-9]{16})/[0-9]{10}$',
  ).firstMatch(bannerId);
  return unit?.group(1) == publisher ? bannerId : null;
}

final _unit = androidBannerId(
  release: kReleaseMode,
  appId: const String.fromEnvironment('ADMOB_ANDROID_APP_ID'),
  bannerId: const String.fromEnvironment('ADMOB_ANDROID_BANNER_ID'),
);

bool get androidAdsEnabled => !kIsWeb && Platform.isAndroid && _unit != null;

enum AdPlacement {
  history,
  shop,
  streak,
  fridge,
  toothpaste,
  sheets;

  bool get isPicker => this == fridge || this == toothpaste || this == sheets;

  bool fits(Size size) =>
      size.width >= AdSize.banner.width &&
      size.height >= (isPicker ? 680 : 480);

  bool showsBanner(
    Size size,
    AdAudience audience, {
    required bool hasFullScreen,
  }) => fits(size) && audience.allowsBanner(hasFullScreen: hasFullScreen);
}

/// A full-screen selection route keeps the ad separate from the game canvas.
class PickerWithBanner extends StatefulWidget {
  const PickerWithBanner({
    super.key,
    required this.placement,
    required this.child,
  });
  final AdPlacement placement;
  final Widget child;

  static SelectionAd of(BuildContext context) =>
      context.findAncestorStateOfType<_PickerWithBannerState>()!.selection;

  @override
  State<PickerWithBanner> createState() => _PickerWithBannerState();
}

class _PickerWithBannerState extends State<PickerWithBanner> {
  final selection = SelectionAd();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(child: widget.child),
      FamilyBanner(placement: widget.placement, selection: selection),
    ],
  );
}

/// Keep this outside scrolling content. Never create a new ad per item or tab.
class FamilyBanner extends StatelessWidget {
  const FamilyBanner({super.key, required this.placement, this.selection});
  final AdPlacement placement;
  final SelectionAd? selection;

  @override
  Widget build(BuildContext context) {
    if (!androidAdsEnabled || !HivService.isRegistered()) {
      return const SizedBox.shrink();
    }
    final user = HivService.getUser();
    final audience = AdAudience.fromAge(user?.age);
    if (audience == null) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        final available = Size(
          box.maxWidth - MediaQuery.paddingOf(context).horizontal,
          MediaQuery.sizeOf(context).height -
              MediaQuery.viewInsetsOf(context).bottom,
        );
        final hasFullScreen = selection?.canPrepare == true;
        final showBanner = placement.showsBanner(
          available,
          audience,
          hasFullScreen: hasFullScreen,
        );
        if (!showBanner && !hasFullScreen) {
          return const SizedBox.shrink();
        }
        return _PlacementBanner(
          key: ValueKey((user?.playerId, audience, placement, showBanner)),
          showBanner: showBanner,
          selection: selection,
          placement: placement,
          audience: audience,
        );
      },
    );
  }
}

class _PlacementBanner extends StatefulWidget {
  const _PlacementBanner({
    super.key,
    required this.showBanner,
    required this.selection,
    required this.audience,
    required this.placement,
  });
  final AdAudience audience;
  final bool showBanner;
  final SelectionAd? selection;
  final AdPlacement placement;

  @override
  State<_PlacementBanner> createState() => _PlacementBannerState();
}

class _PlacementBannerState extends State<_PlacementBanner> {
  // Reopening the same cabinet repeatedly should not generate a stream of ads.
  static final _lastShown = <AdPlacement, DateTime>{};
  BannerAd? _banner;
  bool _loaded = false;
  bool _privacyRequired = false;
  bool _busy = false;
  Timer? _networkRetry;
  int _retrySeconds = 30;
  bool _resumePreparation = false;
  bool _pending = true;
  late final bool _showBanner;
  static Future<InitializationStatus>? _sdk;

  @override
  void initState() {
    super.initState();
    final last = _lastShown[widget.placement];
    final recent =
        widget.placement.isPicker &&
        last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 1);
    _showBanner = widget.showBanner && !recent;
    _pending = _showBanner;
    if (!_showBanner && widget.selection?.canPrepare != true) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (widget.placement.isPicker) {
        await Future<void>.delayed(const Duration(milliseconds: 450));
      }
      if (!mounted) return;
      if (!_active) {
        _resumePreparation = widget.selection != null;
        setState(() => _pending = false);
        return;
      }
      await _prepare();
    });
  }

  // A shop preview can cover this route while consent is being refreshed.
  // Resume the interrupted load on return, never a delayed display.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_resumePreparation || !_active || _busy) return;
    _resumePreparation = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_active) {
        _prepare();
      } else {
        _resumePreparation = true;
      }
    });
  }

  bool get _active =>
      mounted &&
      ModalRoute.isCurrentOf(context) == true &&
      AdAudience.fromAge(HivService.getUser()?.age) == widget.audience;

  void _clear() {
    final old = _banner;
    _banner = null;
    _loaded = false;
    if (old != null) unawaited(old.dispose());
  }

  @override
  void dispose() {
    _networkRetry?.cancel();
    widget.selection?._reset();
    _clear();
    super.dispose();
  }

  void _retryNetwork({bool bannerOnly = false}) {
    if (!mounted || _networkRetry != null) return;
    _networkRetry = Timer(Duration(seconds: _retrySeconds), () {
      _networkRetry = null;
      if (!mounted) return;
      if (!_active ||
          _busy ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        _retryNetwork(bannerOnly: bannerOnly);
        return;
      }
      _prepare(bannerOnly: bannerOnly);
    });
    if (_retrySeconds < 120) _retrySeconds *= 2;
  }

  Future<void> _prepare({bool edit = false, bool bannerOnly = false}) async {
    if (_busy || !_active) return;
    _networkRetry?.cancel();
    _networkRetry = null;
    _busy = true;
    if (edit) {
      SelectionAd._privacyVersion++;
      widget.selection?._reset();
      setState(() {
        _clear();
        _pending = true;
      });
    }
    final consent = ConsentInformation.instance;
    bool prepared = false;
    try {
      if (edit) {
        FormError? problem;
        await ConsentForm.showPrivacyOptionsForm((error) => problem = error);
        if (problem != null) throw StateError('Privacy options unavailable');
      } else if (!bannerOnly) {
        // Refresh UMP before the first possible ad on each visit. Never fall
        // back to a previous profile's consent when the refresh fails.
        final updated = await refreshAdConsent(
          consent,
          widget.audience.consentParameters,
        );
        if (!updated) {
          _retryNetwork();
          return;
        }
        if (!_active) return;
        if (widget.audience == AdAudience.adult) {
          final status = await consent.getPrivacyOptionsRequirementStatus();
          if (!_active) return;
          setState(
            () =>
                _privacyRequired =
                    status == PrivacyOptionsRequirementStatus.required,
          );
          FormError? problem;
          await ConsentForm.loadAndShowConsentFormIfRequired(
            (error) => problem = error,
          );
          if (problem != null) return;
        }
      }

      if (!_active) return;
      final permitted = await consent.canRequestAds();
      if (!permitted || !_active) return;
      final ads = MobileAds.instance;
      // Next-Gen needs initialization before it can read request settings.
      const nextGen = kDebugMode || bool.fromEnvironment('USE_NEXT_GEN_SDK');
      if (nextGen) {
        await (_sdk ??= ads.initialize());
        if (!_active) return;
      }
      await ads.updateRequestConfiguration(widget.audience.configuration);
      if (!_active) return;
      if (!nextGen) await (_sdk ??= ads.initialize());
      if (!_active) return;
      prepared = true;
      if (!bannerOnly) {
        widget.selection?._authorized(widget.audience);
      }
      if (!_showBanner) return;
      final ad = BannerAd(
        adUnitId: _unit!,
        size: AdSize.banner,
        request: familyAdRequest,
        listener: BannerAdListener(
          onAdImpression: (ad) {
            if (mounted && ad == _banner && widget.placement.isPicker) {
              _lastShown[widget.placement] = DateTime.now();
            }
          },
          onAdLoaded: (ad) {
            if (mounted && ad == _banner) {
              _retrySeconds = 30;
              setState(() => _loaded = true);
            }
          },
          onAdFailedToLoad: (ad, error) {
            if (!mounted || ad != _banner) return;
            if (kDebugMode) {
              debugPrint('[AdMob] banner load failed (${error.code})');
            }
            setState(_clear);
            if (error.code == 0 || error.code == 2) {
              _retryNetwork(bannerOnly: true);
            }
          },
        ),
      );
      _banner = ad;
      await ad.load();
    } catch (error) {
      if (!mounted) return;
      if (kDebugMode) {
        debugPrint(
          error is MissingPluginException
              ? '[AdMob] Native plugin unavailable. Rebuild and reinstall the app.'
              : '[AdMob] preparation failed (${error.runtimeType})',
        );
      }
      setState(_clear);
      if (!edit && error is! MissingPluginException) {
        _retryNetwork(bannerOnly: prepared);
      }
      if (edit) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('ad_privacy_error'))));
      }
    } finally {
      _busy = false;
      if (mounted &&
          !edit &&
          !prepared &&
          widget.selection != null &&
          !_active) {
        _resumePreparation = true;
      }
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Reserve space while loading. Release it on consent or ad failure.
    final reserve = _showBanner && (_pending || _banner != null);
    if (!reserve && !_privacyRequired) return const SizedBox.shrink();
    return Material(
      color: const Color(0xfff4f7ff),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Divider(height: 1, color: Color(0xffd6dfef)),
            const SizedBox(height: 12),
            if (_privacyRequired)
              TextButton.icon(
                onPressed: _busy ? null : () => _prepare(edit: true),
                icon: const Icon(Icons.privacy_tip_outlined),
                label: Text(context.tr('ad_privacy')),
              ),
            if (reserve) ...[
              const SizedBox(height: 8),
              Opacity(
                opacity: _loaded ? 1 : 0,
                child: Text(
                  context.tr('ad_label'),
                  style: const TextStyle(
                    color: Color(0xff4e6084),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: AdSize.banner.height.toDouble(),
                width: AdSize.banner.width.toDouble(),
                child:
                    _loaded && _banner != null ? AdWidget(ad: _banner!) : null,
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
