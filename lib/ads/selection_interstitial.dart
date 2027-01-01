part of 'family_banner.dart';

String? selectionUnitId({
  required bool release,
  required String appId,
  required String bannerId,
  required String interstitialId,
}) {
  if (!release) return 'ca-app-pub-3940256099942544/1033173712';
  if (interstitialId == bannerId) return null;
  return androidBannerId(release: true, appId: appId, bannerId: interstitialId);
}

/// The SDK controls the close button. Configure family units only for inventory
/// that supports dismissal within five seconds. Never fall back to adult IDs.
typedef FullScreenUnits = ({String? interstitial, String? rewarded});

FullScreenUnits fullScreenUnitsFor(
  AdAudience? audience, {
  bool release = kReleaseMode,
  String appId = const String.fromEnvironment('ADMOB_ANDROID_APP_ID'),
  String bannerId = const String.fromEnvironment('ADMOB_ANDROID_BANNER_ID'),
  String interstitialId = const String.fromEnvironment(
    'ADMOB_ANDROID_INTERSTITIAL_ID',
  ),
  String rewardedId = const String.fromEnvironment('ADMOB_ANDROID_REWARDED_ID'),
  String familyInterstitialId = const String.fromEnvironment(
    'ADMOB_ANDROID_FAMILY_INTERSTITIAL_ID',
  ),
  String familyRewardedId = const String.fromEnvironment(
    'ADMOB_ANDROID_FAMILY_REWARDED_ID',
  ),
}) {
  if (audience == null ||
      androidBannerId(release: release, appId: appId, bannerId: bannerId) ==
          null) {
    return (interstitial: null, rewarded: null);
  }
  final family = audience != AdAudience.adult;
  final full = family ? familyInterstitialId : interstitialId;
  final reward = family ? familyRewardedId : rewardedId;
  final interstitial = selectionUnitId(
    release: release,
    appId: appId,
    bannerId: bannerId,
    interstitialId: full,
  );
  if (audience == AdAudience.child) {
    // Never reuse an adult or rewarded unit for a child's interstitial.
    final conflict =
        release &&
        (full == interstitialId ||
            full == rewardedId ||
            full == familyRewardedId);
    return (interstitial: conflict ? null : interstitial, rewarded: null);
  }
  return (
    interstitial: interstitial,
    rewarded: accessoryRewardUnitId(
      release: release,
      appId: appId,
      bannerId: bannerId,
      interstitialId: full,
      rewardedId: reward,
    ),
  );
}

final _units = {
  for (final audience in AdAudience.values)
    audience: fullScreenUnitsFor(audience),
};

/// Shared across the shop and every cabinet. The user already opened a menu
/// and chose an item before the first opportunity. Skip at least one further
/// completion and enforce the same one-minute interval for every age group.
class SelectionFrequency {
  DateTime? _last;
  bool _skipped = false;

  static const interval = Duration(seconds: 60);

  bool eligible(DateTime now) {
    final last = _last;
    return last == null || (_skipped && now.difference(last) >= interval);
  }

  void completedWithoutAd() => _skipped = true;
  void displayed(DateTime now) {
    _last = now;
    _skipped = false;
  }
}

/// One controller per menu. No ad can open from a load callback, a timer,
/// cancelling a picker, previewing an item, or dragging food.
class SelectionAd {
  SelectionAd({this.accessoryReward});

  final AccessoryReward? accessoryReward;
  static final _frequency = SelectionFrequency();
  static int _privacyVersion = 0;
  SelectionSession? _session;

  static AdAudience? get _audience =>
      androidAdsEnabled ? AdAudience.fromAge(HivService.getUser()?.age) : null;

  static bool get enabled => _units[_audience]?.interstitial != null;

  bool get canPrepare =>
      enabled ||
      (accessoryReward != null && _units[_audience]?.rewarded != null);

  void _authorized(AdAudience audience) {
    _reset();
    if (audience != _audience) return;
    final units = _units[audience]!;
    final player = HivService.getUser()?.playerId;
    final consent = _privacyVersion;
    bool sameSession() =>
        audience == _audience &&
        consent == _privacyVersion &&
        player == HivService.getUser()?.playerId;
    if (units.rewarded case final rewardId?) {
      accessoryReward?._prepare(
        allowed: sameSession,
        load:
            (callback) => RewardedAd.load(
              adUnitId: rewardId,
              request: familyAdRequest,
              rewardedAdLoadCallback: callback,
            ),
      );
    }
    final interstitialId = units.interstitial;
    if (interstitialId == null) return;
    _session = SelectionSession(
      frequency: _frequency,
      allowed: sameSession,
      load:
          (callback) => InterstitialAd.load(
            adUnitId: interstitialId,
            request: familyAdRequest,
            adLoadCallback: callback,
          ),
      // Never send a production request to a sample inventory source.
      loadDemo:
          kDebugMode
              ? (callback) => InterstitialAd.load(
                adUnitId: '/21775744923/example/interstitial',
                request: const AdManagerAdRequest(nonPersonalizedAds: true),
                adLoadCallback: callback,
              )
              : null,
    )..preload();
  }

  void _reset() {
    accessoryReward?._reset();
    _session?.dispose();
    _session = null;
  }

  VoidCallback onTap(BuildContext context) => _session?.onTap(context) ?? () {};
}

/// An interstitial is single-use. Buffer its replacement independently of
/// the display cooldown, and release it when this menu loses authorization.
class SelectionSession {
  SelectionSession({
    required this.frequency,
    required this.allowed,
    required this.load,
    this.loadDemo,
    this.now = DateTime.now,
  });

  final SelectionFrequency frequency;
  final bool Function() allowed;
  final Future<void> Function(InterstitialAdLoadCallback) load;
  final Future<void> Function(InterstitialAdLoadCallback)? loadDemo;
  final DateTime Function() now;
  static bool _showing = false;
  InterstitialAd? _ready;
  bool _triedDemo = false;
  DateTime? _loadedAt;
  bool _loading = false;
  int _attempt = 0;
  bool _disposed = false;
  Timer? _timer;
  int _retrySeconds = 30;

  bool get _active => !_disposed && allowed();

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _ready?.dispose();
    _ready = null;
  }

  void _failed() {
    if (!_loading) return;
    _attempt++;
    _timer?.cancel();
    _loading = false;
    if (!_active) return;
    _timer = Timer(Duration(seconds: _retrySeconds), () {
      _timer = null;
      preload();
    });
    if (_retrySeconds < 120) _retrySeconds *= 2;
  }

  void _expire(InterstitialAd ad) {
    if (_ready != ad) return;
    _timer?.cancel();
    _timer = null;
    _ready = null;
    ad.dispose();
    preload();
  }

  Future<void> preload() async {
    if (!_active || _loading || _ready != null || _timer != null) return;
    _loading = true;
    await _request(demo: false);
  }

  Future<void> _request({required bool demo}) async {
    _timer?.cancel();
    final attempt = ++_attempt;
    _timer = Timer(const Duration(seconds: 60), () {
      if (attempt != _attempt) return;
      if (kDebugMode) debugPrint('[AdMob] interstitial request timed out');
      _failed();
    });
    final source = demo ? 'Google Ad Manager demo' : 'AdMob';
    void loaded(InterstitialAd ad) {
      if (attempt != _attempt || !_loading || !_active) {
        ad.dispose();
        return;
      }
      _timer?.cancel();
      _loading = false;
      _triedDemo = false;
      _retrySeconds = 30;
      if (kDebugMode) debugPrint('[AdMob] interstitial ready ($source)');
      _loadedAt = now();
      _ready = ad;
      _timer = Timer(const Duration(minutes: 50), () => _expire(ad));
    }

    void failed(LoadAdError error) {
      if (attempt != _attempt || !_loading || !_active) return;
      if (kDebugMode) {
        debugPrint(
          '[AdMob] $source interstitial load failed (${error.code}): ${error.message}',
        );
      }
      // Try a second sample once per outage. Backoff retries use AdMob only.
      if (kDebugMode && !_triedDemo && error.code == 3 && loadDemo != null) {
        _triedDemo = true;
        unawaited(_request(demo: true));
        return;
      }
      _failed();
    }

    try {
      final loader = demo ? loadDemo! : load;
      await loader(
        InterstitialAdLoadCallback(
          onAdLoaded: loaded,
          onAdFailedToLoad: failed,
        ),
      );
    } catch (_) {
      if (attempt == _attempt) _failed();
    }
  }

  /// Snapshot readiness at tap time. A late load cannot interrupt a later
  /// action. The caller runs this callback only if the selection succeeded.
  VoidCallback onTap(BuildContext context) {
    final ad = _ready;
    final tapped = now();
    var consumed = false;
    return () {
      if (consumed) return;
      consumed = true;
      if (!_active ||
          !context.mounted ||
          ModalRoute.of(context)?.isCurrent != true ||
          _showing ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      final time = now();
      if (ad == null ||
          ad != _ready ||
          !frequency.eligible(tapped) ||
          time.difference(tapped) > const Duration(milliseconds: 600)) {
        // Keep a fresh ad buffered during a skipped selection.
        if (kDebugMode) {
          debugPrint(
            ad == null
                ? '[AdMob] waiting for ad'
                : '[AdMob] skipped by interval or tap timing',
          );
        }
        frequency.completedWithoutAd();
        preload();
        return;
      }
      if (time.difference(_loadedAt!) >= const Duration(minutes: 50)) {
        frequency.completedWithoutAd();
        _expire(ad);
        return;
      }
      _timer?.cancel();
      _timer = null;
      _ready = null;
      unawaited(_show(ad));
    };
  }

  Future<void> _show(InterstitialAd ad) async {
    _showing = true;
    var finished = false;
    var shown = false;
    void recordDisplay() {
      if (shown || finished) return;
      shown = true;
      if (kDebugMode) debugPrint('[AdMob] interstitial displayed');
      frequency.displayed(now());
    }

    void finish() {
      if (finished) return;
      finished = true;
      _showing = false;
      ad.dispose();
      preload();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => recordDisplay(),
      onAdDismissedFullScreenContent: (_) {
        recordDisplay();
        finish();
      },
      onAdFailedToShowFullScreenContent: (_, _) => finish(),
    );
    try {
      await ad.show();
    } catch (_) {
      finish();
    }
  }
}

/// Keep the notice stable while the network request is loading.
class SelectionLabel extends StatelessWidget {
  const SelectionLabel({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled || !SelectionAd.enabled) return child;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        Text(
          context.tr('selection_ad_notice'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
