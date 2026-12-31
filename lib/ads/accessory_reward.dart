part of 'family_banner.dart';

String? accessoryRewardUnitId({
  required bool release,
  required String appId,
  required String bannerId,
  required String interstitialId,
  required String rewardedId,
}) {
  if (!release) return 'ca-app-pub-3940256099942544/5224354917';
  if (rewardedId == bannerId || rewardedId == interstitialId) return null;
  return androidBannerId(release: true, appId: appId, bannerId: rewardedId);
}

/// One optional, single-use offer for the shop. Loading never opens an ad.
class AccessoryReward extends ChangeNotifier {
  bool Function()? _allowed;
  Future<void> Function(RewardedAdLoadCallback)? _load;
  RewardedAd? _ready;
  bool _loading = false;
  int _generation = 0;
  Timer? _timer;

  bool get ready => _ready != null && _allowed?.call() == true;
  bool get loading => _loading && _allowed?.call() == true;

  void _prepare({
    required bool Function() allowed,
    required Future<void> Function(RewardedAdLoadCallback) load,
  }) {
    _reset();
    _allowed = allowed;
    _load = load;
    preload();
  }

  @visibleForTesting
  void prepareForTest({
    required bool Function() allowed,
    required Future<void> Function(RewardedAdLoadCallback) load,
  }) => _prepare(allowed: allowed, load: load);

  void _reset() {
    _generation++;
    _loading = false;
    _timer?.cancel();
    _timer = null;
    _ready?.dispose();
    _ready = null;
    _allowed = null;
    _load = null;
  }

  @override
  void dispose() {
    _reset();
    super.dispose();
  }

  // Retry on a later accessory preview, without polling while the shop is idle.
  Future<void> preload() async {
    final load = _load;
    if (load == null || _timer != null || _allowed?.call() != true) return;
    _loading = true;
    final attempt = ++_generation;
    void failed() {
      if (attempt != _generation) return;
      _loading = false;
      _generation++;
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 30), () => _timer = null);
      notifyListeners();
    }

    _timer = Timer(const Duration(seconds: 60), failed);
    try {
      await load(
        RewardedAdLoadCallback(
          onAdFailedToLoad: (error) {
            if (kDebugMode) {
              debugPrint('[AdMob] rewarded load failed (${error.code})');
            }
            failed();
          },
          onAdLoaded: (ad) {
            if (attempt != _generation || _allowed?.call() != true) {
              ad.dispose();
              return;
            }
            _generation++;
            _loading = false;
            _timer?.cancel();
            _ready = ad;
            _timer = Timer(const Duration(minutes: 50), () {
              _timer = null;
              _ready = null;
              ad.dispose();
              notifyListeners();
            });
            notifyListeners();
          },
        ),
      );
    } catch (_) {
      failed();
    }
  }

  Future<void> show(BuildContext context, VoidCallback onEarned) async {
    final ad = _ready;
    final allowed = _allowed;
    if (ad == null ||
        allowed == null ||
        !allowed() ||
        SelectionSession._showing ||
        !context.mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    SelectionSession._showing = true;
    _ready = null;
    _timer?.cancel();
    _timer = null;
    notifyListeners();
    var earned = false;
    var finished = false;
    void finish({required bool displayed}) {
      if (finished) return;
      finished = true;
      SelectionSession._showing = false;
      if (displayed) SelectionAd._frequency.displayed(DateTime.now());
      ad.dispose();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => finish(displayed: true),
      onAdFailedToShowFullScreenContent: (_, _) => finish(displayed: false),
    );
    try {
      await ad.show(
        onUserEarnedReward: (_, _) {
          if (earned || finished || !allowed()) return;
          earned = true;
          onEarned();
        },
      );
    } catch (_) {
      finish(displayed: false);
    }
  }
}
