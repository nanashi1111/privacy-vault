import 'package:flutter/widgets.dart';
import 'package:google_ads_kit/src/ad_preload_dialog.dart';
import 'package:google_ads_kit/src/config/google_ads.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Represents the result status of an [InterstitialAdController.show] call.
enum InterstitialShowResult {
  /// Ad was shown successfully.
  shown,

  /// Ad was not ready — not yet loaded or already consumed.
  notReady,

  /// The display interval has not elapsed since the last ad was shown.
  blocked,

  /// SDK threw an error while attempting to show the ad.
  error,
}

/// Controls loading and showing a full-screen interstitial ad.
///
/// Pre-load the ad well before you need to show it to ensure it's ready.
/// After the ad is dismissed, call [load] again to queue the next one.
///
/// ```dart
/// final controller = InterstitialAdController();
/// await controller.load();
///
/// // Later, on e.g. level complete:
/// await controller.show();
/// ```
class InterstitialAdController extends ChangeNotifier {
  InterstitialAdController({
    this.onAdShown,
    this.onAdDismissed,
    this.onAdFailedToShow,
    this.onAdLoaded,
    this.onAdFailedToLoad,
    this.onAdClicked,
    this.onAdImpression,
    this.autoReload = true,
    this.displayInterval = const Duration(seconds: 30),
  }) {
    _loadLastShownAt();
  }

  static const _kLastShownAtKey = 'google_ads_kit_interstitial_last_shown_at';

  /// Called just before the ad is shown (after [show] succeeds).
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

  /// Minimum duration between two consecutive ad displays.
  /// Defaults to 30 seconds. Can be updated at runtime.
  Duration displayInterval;

  InterstitialAd? _ad;
  bool _isLoaded = false;
  bool _isDisposed = false;
  bool _isShowing = false;
  DateTime? _lastShownAt;

  /// Whether an interstitial ad is loaded and ready to show.
  bool get isLoaded => _isLoaded;

  /// Restores the last-shown timestamp from persistent storage.
  Future<void> _loadLastShownAt() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final millis = prefs.getInt(_kLastShownAtKey);
      if (millis != null) {
        _lastShownAt = DateTime.fromMillisecondsSinceEpoch(millis);
      }
    } catch (_) {
      // Silently ignore — worst case we lose the persisted timestamp.
    }
  }

  /// Persists the last-shown timestamp to storage.
  Future<void> _saveLastShownAt(DateTime time) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kLastShownAtKey, time.millisecondsSinceEpoch);
    } catch (_) {
      // Silently ignore.
    }
  }

  /// Loads an interstitial ad. Any previously loaded ad is discarded.
  Future<void> load() async {
    assert(GoogleAds.isInitialized,
        'GoogleAds must be initialized before loading ads.');
    if (!GoogleAds.isEnabled || !GoogleAds.canRequestAds || _isDisposed) return;

    _discardAd();

    await InterstitialAd.load(
      adUnitId: GoogleAds.config.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          if (_isDisposed) {
            ad.dispose();
            return;
          }
          _ad = ad;
          _isLoaded = true;
          _attachFullScreenCallbacks(ad);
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

  /// Shows the interstitial ad.
  ///
  /// If [context] is provided, a brief preload dialog is shown for 1 second
  /// before the actual ad appears.
  ///
  /// Returns [InterstitialShowResult.shown] if successful,
  /// [InterstitialShowResult.notReady] if the ad is not loaded yet,
  /// or [InterstitialShowResult.error] if the SDK throws.
  Future<InterstitialShowResult> show({BuildContext? context}) async {
    if (!GoogleAds.isEnabled || !GoogleAds.canRequestAds) {
      return InterstitialShowResult.blocked;
    }
    if (_isShowing) return InterstitialShowResult.blocked;
    if (!_isLoaded || _ad == null) return InterstitialShowResult.notReady;

    if (_lastShownAt != null &&
        DateTime.now().difference(_lastShownAt!) < displayInterval) {
      return InterstitialShowResult.blocked;
    }

    _isShowing = true;

    if (context != null && context.mounted) {
      await showAdPreloadDialog(context);
      if (!context.mounted) {
        _isShowing = false;
        return InterstitialShowResult.error;
      }
    }

    try {
      await _ad!.show();
      return InterstitialShowResult.shown;
    } catch (e) {
      _isShowing = false;
      debugPrint('[InterstitialAdController] show() error: $e');
      return InterstitialShowResult.error;
    }
  }

  void _attachFullScreenCallbacks(InterstitialAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => onAdShown?.call(),
      onAdDismissedFullScreenContent: (_) {
        _isShowing = false;
        _isLoaded = false;
        final now = DateTime.now();
        _lastShownAt = now;
        _saveLastShownAt(now);
        _ad?.dispose();
        _ad = null;
        notifyListeners();
        onAdDismissed?.call();
        if (autoReload) load();
      },
      onAdFailedToShowFullScreenContent: (_, error) {
        _isShowing = false;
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
