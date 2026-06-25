import 'package:flutter/widgets.dart';
import 'package:google_ads_kit/src/ad_preload_dialog.dart';
import 'package:google_ads_kit/src/config/google_ads.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Rewarded interstitial ads are full-screen ads that can be shown without
/// requiring an explicit opt-in (unlike rewarded video). The user can still
/// skip the ad.
///
/// Usage is identical to [RewardedAdController].
class RewardedInterstitialAdController extends ChangeNotifier {
  RewardedInterstitialAdController({
    this.onRewarded,
    this.onAdShown,
    this.onAdDismissed,
    this.onAdFailedToShow,
    this.onAdLoaded,
    this.onAdFailedToLoad,
    this.onAdClicked,
    this.onAdImpression,
    this.autoReload = true,
  });

  final void Function(RewardItem reward)? onRewarded;
  final VoidCallback? onAdShown;
  final VoidCallback? onAdDismissed;
  final void Function(AdError error)? onAdFailedToShow;
  final VoidCallback? onAdLoaded;
  final void Function(LoadAdError error)? onAdFailedToLoad;
  final VoidCallback? onAdClicked;
  final VoidCallback? onAdImpression;
  final bool autoReload;

  RewardedInterstitialAd? _ad;
  bool _isLoaded = false;
  bool _isDisposed = false;

  bool get isLoaded => _isLoaded;

  Future<void> load() async {
    assert(GoogleAds.isInitialized,
        'GoogleAds must be initialized before loading ads.');
    if (!GoogleAds.isEnabled || !GoogleAds.canRequestAds) return;
    assert(
      GoogleAds.config.rewardedInterstitialAdUnitId != null,
      'rewardedInterstitialAdUnitId must be set in AdsConfig.',
    );
    if (_isDisposed) return;

    _discardAd();

    await RewardedInterstitialAd.load(
      adUnitId: GoogleAds.config.rewardedInterstitialAdUnitId!,
      request: const AdRequest(),
      rewardedInterstitialAdLoadCallback:
          RewardedInterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          if (_isDisposed) {
            ad.dispose();
            return;
          }
          _ad = ad;
          _isLoaded = true;
          _attachCallbacks(ad);
          onAdLoaded?.call();
          notifyListeners();
        },
        onAdFailedToLoad: (error) {
          if (_isDisposed) return;
          _isLoaded = false;
          onAdFailedToLoad?.call(error);
          notifyListeners();
        },
      ),
    );
  }

  /// Shows the rewarded interstitial ad.
  ///
  /// If [context] is provided, a brief preload dialog is shown for 1 second
  /// before the actual ad appears.
  Future<bool> show({BuildContext? context}) async {
    if (!GoogleAds.isEnabled || !GoogleAds.canRequestAds) return false;
    if (!_isLoaded || _ad == null) return false;

    if (context != null && context.mounted) {
      await showAdPreloadDialog(context);
      if (!context.mounted) return false;
    }

    try {
      await _ad!.show(onUserEarnedReward: (_, reward) => onRewarded?.call(reward));
      return true;
    } catch (e) {
      debugPrint('[RewardedInterstitialAdController] show() error: $e');
      return false;
    }
  }

  void _attachCallbacks(RewardedInterstitialAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => onAdShown?.call(),
      onAdDismissedFullScreenContent: (_) {
        _isLoaded = false;
        _ad?.dispose();
        _ad = null;
        notifyListeners();
        onAdDismissed?.call();
        if (autoReload) load();
      },
      onAdFailedToShowFullScreenContent: (_, error) {
        _isLoaded = false;
        _ad?.dispose();
        _ad = null;
        notifyListeners();
        onAdFailedToShow?.call(error);
      },
      onAdClicked: (_) => onAdClicked?.call(),
      onAdImpression: (_) => onAdImpression?.call(),
    );
  }

  void _discardAd() {
    _ad?.dispose();
    _ad = null;
    _isLoaded = false;
  }

  @override
  void dispose() {
    _isDisposed = true;
    _discardAd();
    super.dispose();
  }
}
