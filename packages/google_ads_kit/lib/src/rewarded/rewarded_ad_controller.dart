import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:google_ads_kit/src/ad_preload_dialog.dart';
import 'package:google_ads_kit/src/config/google_ads.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// The reward earned from a rewarded ad.
class AdReward {
  const AdReward({required this.type, required this.amount});

  /// The reward item type (e.g. "coins").
  final String type;

  /// The reward amount.
  final num amount;

  @override
  String toString() => 'AdReward(type: $type, amount: $amount)';
}

/// Represents the result status of a [RewardedAdController.show] call.
enum RewardedShowResult {
  /// Ad was shown and the user earned the reward.
  rewarded,

  /// Ad was shown but dismissed before earning the reward.
  dismissed,

  /// Ad was not ready — not yet loaded or already consumed.
  notReady,

  /// SDK threw an error while attempting to show the ad.
  error,
}

/// Controls loading and showing a rewarded video ad.
///
/// Pre-load well before showing. After the ad is dismissed (rewarded or not),
/// call [load] again to queue the next one.
///
/// ```dart
/// final controller = RewardedAdController(
///   onRewarded: (reward) => grantCoins(reward.amount),
/// );
/// await controller.load();
///
/// // On "Watch ad for extra life" button tap:
/// await controller.show();
/// ```
class RewardedAdController extends ChangeNotifier {
  RewardedAdController({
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

  /// Called when the user earns a reward. This is the primary callback
  /// you need to grant in-app rewards.
  final void Function(AdReward reward)? onRewarded;

  /// Called just before the ad enters full-screen.
  final VoidCallback? onAdShown;

  /// Called when the full-screen ad is dismissed.
  final VoidCallback? onAdDismissed;

  /// Called when the SDK fails to show the loaded ad.
  final void Function(AdError error)? onAdFailedToShow;

  /// Called when a new ad finishes loading successfully.
  final VoidCallback? onAdLoaded;

  /// Called when loading the ad fails.
  final void Function(LoadAdError error)? onAdFailedToLoad;

  /// Called when the user clicks the ad.
  final VoidCallback? onAdClicked;

  /// Called when an impression is recorded.
  final VoidCallback? onAdImpression;

  /// When `true`, automatically calls [load] after the ad is dismissed.
  /// Defaults to `true`.
  final bool autoReload;

  RewardedAd? _ad;
  bool _isLoaded = false;
  bool _isDisposed = false;

  /// Whether a rewarded ad is loaded and ready to show.
  bool get isLoaded => _isLoaded;

  /// Loads a rewarded ad. Any previously loaded ad is discarded.
  Future<void> load() async {
    assert(GoogleAds.isInitialized,
        'GoogleAds must be initialized before loading ads.');
    if (!GoogleAds.isEnabled || !GoogleAds.canRequestAds || _isDisposed) return;

    _discardAd();

    await RewardedAd.load(
      adUnitId: GoogleAds.config.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (_isDisposed) {
            ad.dispose();
            return;
          }
          _ad = ad;
          _isLoaded = true;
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

  /// Shows the rewarded ad.
  ///
  /// If [context] is provided, a brief preload dialog is shown for 1 second
  /// before the actual ad appears.
  ///
  /// Returns [RewardedShowResult.rewarded] if the user completed the video,
  /// [RewardedShowResult.dismissed] if they closed early,
  /// [RewardedShowResult.notReady] if not loaded,
  /// or [RewardedShowResult.error] on SDK error.
  Future<RewardedShowResult> show({BuildContext? context}) async {
    if (!GoogleAds.isEnabled || !GoogleAds.canRequestAds) {
      return RewardedShowResult.notReady;
    }
    if (!_isLoaded || _ad == null) {
      if (autoReload) unawaited(load());
      return RewardedShowResult.notReady;
    }

    if (context != null && context.mounted) {
      await showAdPreloadDialog(context);
      if (!context.mounted) return RewardedShowResult.error;
    }

    final completer = Completer<RewardedShowResult>();
    bool rewarded = false;

    // Override callbacks here so the local completer and rewarded flag
    // are captured — this is the only way to await the full dismissal.
    _ad!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => onAdShown?.call(),
      onAdDismissedFullScreenContent: (_) {
        _isLoaded = false;
        _ad?.dispose();
        _ad = null;
        notifyListeners();
        if (autoReload) unawaited(load());
        onAdDismissed?.call();
        if (!completer.isCompleted) {
          completer.complete(
            rewarded
                ? RewardedShowResult.rewarded
                : RewardedShowResult.dismissed,
          );
        }
      },
      onAdFailedToShowFullScreenContent: (_, error) {
        _isLoaded = false;
        _ad?.dispose();
        _ad = null;
        notifyListeners();
        onAdFailedToShow?.call(error);
        if (autoReload) unawaited(load());
        if (!completer.isCompleted) {
          completer.complete(RewardedShowResult.error);
        }
      },
      onAdClicked: (_) => onAdClicked?.call(),
      onAdImpression: (_) => onAdImpression?.call(),
    );

    try {
      await _ad!.show(
        onUserEarnedReward: (_, reward) {
          rewarded = true;
          onRewarded?.call(AdReward(type: reward.type, amount: reward.amount));
        },
      );
      // Wait until the full-screen ad is dismissed before returning.
      return await completer.future;
    } catch (e) {
      debugPrint('[RewardedAdController] show() error: $e');
      if (autoReload) unawaited(load());
      if (!completer.isCompleted) completer.complete(RewardedShowResult.error);
      return RewardedShowResult.error;
    }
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
