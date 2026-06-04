import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/widgets.dart';
import 'package:google_ads_kit/src/interstitial/interstitial_ad_controller.dart';
import 'package:google_ads_kit/src/open_app/open_app_ad_controller.dart';

/// Singleton that automatically shows interstitial ads on forward navigation
/// and an app open ad when the app returns to the foreground from background.
///
/// Both ad types share a single display interval — if an interstitial was
/// just shown, the open app ad will be blocked until the interval elapses,
/// and vice versa.
///
/// The display interval is fetched from Firebase Remote Config using the key
/// `interstitial_ad_display_interval` (value in seconds). If the key is not
/// set, the [defaultDisplayInterval] passed to [init] is used instead.
class AutoInterstitialManager with WidgetsBindingObserver {
  AutoInterstitialManager._();

  static final instance = AutoInterstitialManager._();

  InterstitialAdController? _interstitial;
  OpenAppAdController? _openApp;
  GlobalKey<NavigatorState>? _navigatorKey;
  bool _initialized = false;
  bool _activated = false;
  late String _remoteConfigKey;

  /// Shared timestamp of the last ad shown (interstitial or app open).
  DateTime? _lastAdShownAt;

  /// When `true`, the next app-resume will skip showing an app open ad.
  /// Set after the user clicks on an ad (banner / interstitial), so the
  /// return-to-app doesn't immediately pop a second full-screen ad.
  bool _skipNextOpenAppShow = false;

  /// Shared display interval applied to both interstitial and app open ads.
  late Duration _displayInterval;

  StreamSubscription? _remoteConfigSubscription;

  /// Call once from `main()` after [GoogleAds.initialize].
  /// Pass the app's [navigatorKey] so the preload dialog can be shown.
  ///
  /// The [defaultDisplayInterval] is used when the Remote Config key
  /// is not set. The [displayIntervalRemoteConfigKey] specifies the
  /// Firebase Remote Config key used to fetch the display interval
  /// (value in seconds).
  ///
  /// When [enableOpenAppAd] is `true`, an app open ad is loaded and shown
  /// automatically when the app returns to the foreground.
  Future<void> init({
    GlobalKey<NavigatorState>? navigatorKey,
    Duration defaultDisplayInterval = const Duration(seconds: 30),
    String displayIntervalRemoteConfigKey = 'interstitial_ad_display_interval',
    bool enableOpenAppAd = true,
  }) async {
    _navigatorKey = navigatorKey;
    if (_initialized) return;
    _initialized = true;

    _remoteConfigKey = displayIntervalRemoteConfigKey;
    _displayInterval = defaultDisplayInterval;

    // Fetch display interval from Firebase Remote Config.
    await _fetchDisplayIntervalFromRemoteConfig(defaultDisplayInterval);

    _interstitial = InterstitialAdController(
      displayInterval: _displayInterval,
      autoReload: true,
      onAdShown: _recordAdShown,
      onAdClicked: suppressNextOpenAppShow,
    );
    unawaited(_interstitial!.load());

    if (enableOpenAppAd) {
      _openApp = OpenAppAdController(
        autoShowOnResume: false, // We handle resume ourselves below.
        autoReload: true,
        onAdShown: _recordAdShown,
      );
      await _openApp!.load();
    }

    WidgetsBinding.instance.addObserver(this);

    // Listen for real-time Remote Config updates.
    _listenToRemoteConfigUpdates(defaultDisplayInterval);
  }

  /// Fetches the display interval from Firebase Remote Config.
  Future<void> _fetchDisplayIntervalFromRemoteConfig(
    Duration fallback,
  ) async {
    try {
      final remoteConfig = FirebaseRemoteConfig.instance;
      await remoteConfig.setDefaults({
        _remoteConfigKey: fallback.inSeconds,
      });
      await remoteConfig.fetchAndActivate();
      final seconds = remoteConfig.getInt(_remoteConfigKey);
      if (seconds > 0) {
        displayInterval = Duration(seconds: seconds);
      }
    } catch (e) {
      debugPrint(
        '[AutoInterstitialManager] Remote Config fetch failed: $e',
      );
      // Fall back to the default interval — already set.
    }
  }

  /// Subscribes to real-time Remote Config updates so the display interval
  /// adjusts without restarting the app.
  void _listenToRemoteConfigUpdates(Duration fallback) {
    try {
      final remoteConfig = FirebaseRemoteConfig.instance;
      _remoteConfigSubscription =
          remoteConfig.onConfigUpdated.listen((event) async {
        try {
          await remoteConfig.activate();
          if (event.updatedKeys.contains(_remoteConfigKey)) {
            final seconds = remoteConfig.getInt(_remoteConfigKey);
            if (seconds > 0) {
              displayInterval = Duration(seconds: seconds);
            }
          }
        } catch (e) {
          debugPrint(
            '[AutoInterstitialManager] Remote Config activate failed: $e',
          );
        }
      });
    } catch (e) {
      debugPrint(
        '[AutoInterstitialManager] Remote Config listener setup failed: $e',
      );
    }
  }

  /// Call when the main screen is first entered. Ads will not show before this.
  void activate() => _activated = true;

  /// Update the minimum interval between ad displays (both types).
  set displayInterval(Duration value) {
    _displayInterval = value;
    _interstitial?.displayInterval = value;
  }

  /// Whether the shared display interval has elapsed since the last ad.
  bool get _isIntervalElapsed {
    if (_lastAdShownAt == null) return true;
    return DateTime.now().difference(_lastAdShownAt!) >= _displayInterval;
  }

  void _recordAdShown() {
    _lastAdShownAt = DateTime.now();
  }

  /// Suppress the very next app-resume app-open ad.
  ///
  /// Call this when the user clicks on any ad (banner, interstitial, etc.) —
  /// the app will go to the background for the ad click, and we do NOT want
  /// to show an app-open ad on the following resume (both bad UX and against
  /// Google's policies).
  void suppressNextOpenAppShow() {
    _skipNextOpenAppShow = true;
    _recordAdShown();
  }

  /// Try to show an interstitial ad. If blocked or not ready, does nothing.
  Future<void> showInterstitial() async {
    if (!_initialized || !_activated) return;
    if (!_isIntervalElapsed) return;
    final context = _navigatorKey?.currentContext;
    // Fire-and-forget — silently ignore blocked / notReady / error.
    await _interstitial?.show(context: context);
  }

  /// Show an app open ad once on app start (e.g. right after the splash
  /// screen), bypassing both the [activate] gate and the shared display
  /// interval. The caller is expected to invoke [suppressNextOpenAppShow]
  /// after a successful show so the next app-resume doesn't pop another
  /// full-screen ad too soon.
  Future<OpenAppShowResult> showOpenAppOnStart() async {
    if (!_initialized || _openApp == null) {
      return OpenAppShowResult.notReady;
    }
    return await _openApp!.show();
  }

  /// Try to show an app open ad. If not ready, expired, or within the
  /// shared display interval, does nothing.
  Future<void> showOpenApp() async {
    print("Showing open app ad from AutoInterstitialManager");
    if (!_initialized || !_activated || _openApp == null) {
      return;
    }
    if (_skipNextOpenAppShow) {
      _skipNextOpenAppShow = false;
      return;
    }
    if (!_isIntervalElapsed) return;
    await _openApp!.show();
  }

  // -- App lifecycle: show app open ad when app comes back to foreground ----

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      showOpenApp();
    }
  }

  void dispose() {
    _remoteConfigSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _interstitial?.dispose();
    _openApp?.dispose();
  }
}

/// A [NavigatorObserver] that shows an interstitial ad on every forward
/// navigation (push) to a full-screen [PageRoute]. Back navigation (pop) and
/// pushes of modal routes (dialogs, bottom sheets, popup menus, and other
/// [PopupRoute]s) are ignored.
///
/// Filtering out modal pushes prevents the Google Mobile Ads SDK from loading
/// or showing an interstitial during a transient UI transition, which is a
/// known cause of `FlutterAdLoader.loadInterstitial` ANRs reported as
/// "Input dispatching timed out: No focused window".
class AutoInterstitialObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);

    // Skip the very first push (initial route has no previous route).
    if (previousRoute == null) return;
    // Skip dialogs, bottom sheets, popup menus, and other modal overlays.
    if (route is! PageRoute) return;

    // Defer to the next frame — didPush fires mid-navigation, so showing
    // a dialog (which itself pushes a route) would conflict.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AutoInterstitialManager.instance.showInterstitial();
    });
  }
}
