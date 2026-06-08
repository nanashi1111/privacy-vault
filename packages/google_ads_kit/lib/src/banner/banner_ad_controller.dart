import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_ads_kit/src/config/google_ads.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// The display size variant of a banner ad.
enum BannerSize {
  /// 320x50 — standard banner.
  banner,

  /// 320x100 — large banner.
  largeBanner,

  /// 300x250 — medium rectangle (MREC).
  mediumRectangle,

  /// Full-width, adaptive height — recommended for most placements.
  adaptiveBanner,
}

/// Controls the lifecycle of a single banner ad.
///
/// Create one per placement and call [load]. Dispose when the widget
/// owning it is removed from the tree.
///
/// ```dart
/// final controller = BannerAdController(size: BannerSize.adaptiveBanner);
/// await controller.load();
/// // Then embed BannerAdWidget(controller: controller) in your tree.
/// controller.dispose();
/// ```
/// Position for collapsible banner ads.
enum CollapsiblePosition {
  top,
  bottom,
}

class BannerAdController extends ChangeNotifier {
  BannerAdController({
    this.size = BannerSize.adaptiveBanner,
    this.collapsible,
    this.onLoaded,
    this.onFailedToLoad,
    this.onImpression,
    this.onClicked,
  });

  /// The size variant to request.
  final BannerSize size;

  /// When set, requests a collapsible banner at the given position.
  final CollapsiblePosition? collapsible;

  /// Called when the ad loads successfully.
  final VoidCallback? onLoaded;

  /// Called with the [LoadAdError] when loading fails.
  final void Function(LoadAdError error)? onFailedToLoad;

  /// Called when an impression is recorded.
  final VoidCallback? onImpression;

  /// Called when the ad is clicked.
  final VoidCallback? onClicked;

  BannerAd? _ad;
  bool _isLoaded = false;
  bool _isDisposed = false;
  bool _hasError = false;

  /// Whether a banner ad is ready to be displayed.
  bool get isLoaded => _isLoaded;

  /// Whether the last load attempt failed.
  bool get hasError => _hasError;

  /// The underlying [BannerAd] instance — available after [load] succeeds.
  BannerAd? get ad => _ad;

  /// Loads the banner ad. Calling this when an ad is already loaded
  /// disposes the previous ad and loads a fresh one.
  Future<void> load({int? adaptiveWidth}) async {
    // If the SDK hasn't finished initializing yet, wait briefly for it.
    if (!GoogleAds.isInitialized) {
      const pollInterval = Duration(milliseconds: 200);
      const maxWait = Duration(seconds: 10);
      final deadline = DateTime.now().add(maxWait);
      while (!GoogleAds.isInitialized && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(pollInterval);
      }
    }
    if (!GoogleAds.isInitialized ||
        !GoogleAds.isEnabled ||
        !GoogleAds.canRequestAds) {
      notifyListeners();
      return;
    }

    _disposeAd();
    _hasError = false;
    // Notify so the widget rebuilds and shows the shimmer placeholder
    // while the fresh ad is being requested.
    notifyListeners();

    final adSize = await _resolveAdSize(adaptiveWidth);

    final extras = <String, String>{};
    if (collapsible != null) {
      extras['collapsible'] = collapsible == CollapsiblePosition.top ? 'top' : 'bottom';
    }

    _ad = BannerAd(
      adUnitId: GoogleAds.config.bannerAdUnitId,
      size: adSize,
      request: AdRequest(extras: extras),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (_isDisposed) return;
          _isLoaded = true;
          onLoaded?.call();
          notifyListeners();
        },
        onAdFailedToLoad: (_, error) {
          if (_isDisposed) return;
          _isLoaded = false;
          _hasError = true;
          onFailedToLoad?.call(error);
          notifyListeners();
        },
        onAdImpression: (_) => onImpression?.call(),
        onAdClicked: (_) => onClicked?.call(),
      ),
    );

    print("Banner Ad: loading with size ${adSize.width}x${adSize.height}...");
    await _ad!.load();
  }

  Future<AdSize> _resolveAdSize(int? width) async {
    // On Android, collapsible banners require an anchored adaptive size.
    // Using a fixed size (e.g. largeBanner) causes the ad to render doubled —
    // once in the platform view and once as a native overlay.
    // On iOS, fixed sizes work correctly with collapsible, so keep as-is.
    if (collapsible != null && Platform.isAndroid) {
      return _adaptiveSize(width);
    }
    switch (size) {
      case BannerSize.banner:
        return AdSize.banner;
      case BannerSize.largeBanner:
        return AdSize.largeBanner;
      case BannerSize.mediumRectangle:
        return AdSize.mediumRectangle;
      case BannerSize.adaptiveBanner:
        return _adaptiveSize(width);
    }
  }

  Future<AdSize> _adaptiveSize(int? width) async {
    final w = width ?? 375;
    final calculatedSize =
        await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(w);
    if (calculatedSize == null) {
      return AdSize.banner;
    }
    return calculatedSize;
  }

  void _disposeAd() {
    _ad?.dispose();
    _ad = null;
    _isLoaded = false;
  }

  /// Disposes the current ad without disposing the controller itself.
  /// Call [load] again to request a new ad.
  void clear() {
    _disposeAd();
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _disposeAd();
    super.dispose();
  }
}
