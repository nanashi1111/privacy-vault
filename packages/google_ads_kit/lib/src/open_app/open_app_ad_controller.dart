import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:google_ads_kit/src/config/google_ads.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Result of an [OpenAppAdController.show] call.
enum OpenAppShowResult {
  /// Ad was shown successfully.
  shown,

  /// Ad was not ready — not yet loaded or already consumed.
  notReady,

  /// SDK threw an error while attempting to show the ad.
  error,
}

/// Controls loading and showing an app open ad.
///
/// App open ads are shown when the user brings the app to the foreground.
/// Typically used with [WidgetsBindingObserver] to detect app resume.
///
/// ```dart
/// final controller = OpenAppAdController();
/// await controller.load();
///
/// // In didChangeAppLifecycleState:
/// if (state == AppLifecycleState.resumed) {
///   await controller.show();
/// }
/// ```
class OpenAppAdController extends ChangeNotifier
    with WidgetsBindingObserver {
  OpenAppAdController({
    this.onAdShown,
    this.onAdDismissed,
    this.onAdFailedToShow,
    this.onAdLoaded,
    this.onAdFailedToLoad,
    this.onAdClicked,
    this.onAdImpression,
    this.autoReload = true,
    this.autoShowOnResume = true,
    this.maxAdAge = const Duration(hours: 4),
  }) {
    if (autoShowOnResume) {
      WidgetsBinding.instance.addObserver(this);
    }
  }

  /// Called just before the ad is shown.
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
  final bool autoReload;

  /// When `true`, automatically shows the ad when the app resumes.
  final bool autoShowOnResume;

  /// Maximum age of a loaded ad before it's considered stale.
  /// Google recommends not showing ads older than 4 hours.
  final Duration maxAdAge;

  AppOpenAd? _ad;
  bool _isLoaded = false;
  bool _isDisposed = false;
  bool _isShowing = false;
  DateTime? _loadedAt;
  Completer<OpenAppShowResult>? _showCompleter;

  /// Whether an app open ad is loaded and ready to show.
  bool get isLoaded => _isLoaded && !_isAdExpired;

  bool get _isAdExpired {
    if (_loadedAt == null) return true;
    return DateTime.now().difference(_loadedAt!) > maxAdAge;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && autoShowOnResume && !_isShowing) {
      show();
    }
  }

  /// Loads an app open ad. Any previously loaded ad is discarded.
  /// The returned future completes once the SDK delivers either a loaded
  /// ad or a load failure.
  Future<void> load() async {
    assert(GoogleAds.isInitialized,
        'GoogleAds must be initialized before loading ads.');
    if (!GoogleAds.isEnabled || !GoogleAds.canRequestAds || _isDisposed) return;

    _discardAd();

    final completer = Completer<void>();
    await AppOpenAd.load(
      adUnitId: GoogleAds.config.openAppAdUnitId!,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          if (_isDisposed) {
            ad.dispose();
            if (!completer.isCompleted) completer.complete();
            return;
          }
          _ad = ad;
          _isLoaded = true;
          _loadedAt = DateTime.now();
          _attachFullScreenCallbacks(ad);
          onAdLoaded?.call();
          notifyListeners();
          if (!completer.isCompleted) completer.complete();
        },
        onAdFailedToLoad: (error) {
          if (_isDisposed) {
            if (!completer.isCompleted) completer.complete();
            return;
          }
          _isLoaded = false;
          onAdFailedToLoad?.call(error);
          notifyListeners();
          if (!completer.isCompleted) completer.complete();
        },
      ),
    );
    await completer.future;
  }

  /// Shows the app open ad and waits for the user to dismiss it.
  ///
  /// Returns [OpenAppShowResult.shown] after the ad is dismissed,
  /// [OpenAppShowResult.notReady] if the ad is not loaded or expired,
  /// or [OpenAppShowResult.error] if the SDK fails to present or show it.
  Future<OpenAppShowResult> show() async {
    if (!GoogleAds.isEnabled || !GoogleAds.canRequestAds) {
      return OpenAppShowResult.notReady;
    }
    if (_isShowing) return OpenAppShowResult.notReady;
    if (!_isLoaded || _ad == null || _isAdExpired) {
      if (autoReload) unawaited(load());
      return OpenAppShowResult.notReady;
    }

    _isShowing = true;
    final completer = Completer<OpenAppShowResult>();
    _showCompleter = completer;

    try {
      await _ad!.show();
      return await completer.future;
    } catch (e) {
      _isShowing = false;
      _showCompleter = null;
      if (!completer.isCompleted) completer.complete(OpenAppShowResult.error);
      debugPrint('[OpenAppAdController] show() error: $e');
      return OpenAppShowResult.error;
    }
  }

  void _attachFullScreenCallbacks(AppOpenAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => onAdShown?.call(),
      onAdDismissedFullScreenContent: (_) {
        _isShowing = false;
        _isLoaded = false;
        _ad?.dispose();
        _ad = null;
        notifyListeners();
        onAdDismissed?.call();
        final completer = _showCompleter;
        _showCompleter = null;
        if (completer != null && !completer.isCompleted) {
          completer.complete(OpenAppShowResult.shown);
        }
        if (autoReload) unawaited(load());
      },
      onAdFailedToShowFullScreenContent: (_, error) {
        _isShowing = false;
        _isLoaded = false;
        _ad?.dispose();
        _ad = null;
        notifyListeners();
        onAdFailedToShow?.call(error);
        final completer = _showCompleter;
        _showCompleter = null;
        if (completer != null && !completer.isCompleted) {
          completer.complete(OpenAppShowResult.error);
        }
        if (autoReload) unawaited(load());
      },
      onAdClicked: (_) => onAdClicked?.call(),
      onAdImpression: (_) => onAdImpression?.call(),
    );
  }

  void _discardAd() {
    _ad?.dispose();
    _ad = null;
    _isLoaded = false;
    _loadedAt = null;
  }

  @override
  void dispose() {
    _isDisposed = true;
    if (autoShowOnResume) {
      WidgetsBinding.instance.removeObserver(this);
    }
    _discardAd();
    super.dispose();
  }
}
