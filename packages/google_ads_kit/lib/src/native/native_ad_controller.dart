import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_ads_kit/src/config/google_ads.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Controls the lifecycle of a native advanced ad.
///
/// Create one per placement and call [load]. Dispose when the widget
/// owning it is removed from the tree.
///
/// ```dart
/// final controller = NativeAdController(
///   templateType: TemplateType.medium,
/// );
/// await controller.load();
/// // Then embed NativeAdWidget(controller: controller) in your tree.
/// controller.dispose();
/// ```
class NativeAdController extends ChangeNotifier {
  NativeAdController({
    this.templateType = TemplateType.medium,
    this.nativeTemplateStyle,
    this.onLoaded,
    this.onFailedToLoad,
    this.onImpression,
    this.onClicked,
    this.autoReload = false,
  });

  /// The current template type for the native ad (small or medium).
  TemplateType templateType;

  /// Optional custom style for the native ad template.
  /// If not provided, a default style using [templateType] will be used.
  NativeTemplateStyle? nativeTemplateStyle;

  /// Called when the ad loads successfully.
  final VoidCallback? onLoaded;

  /// Called with the [LoadAdError] when loading fails.
  final void Function(LoadAdError error)? onFailedToLoad;

  /// Called when an impression is recorded.
  final VoidCallback? onImpression;

  /// Called when the ad is clicked.
  final VoidCallback? onClicked;

  /// When `true`, automatically reloads after the ad is clicked.
  final bool autoReload;

  NativeAd? _ad;
  bool _isLoaded = false;
  bool _isDisposed = false;
  bool _hasError = false;

  /// Whether a native ad is ready to be displayed.
  bool get isLoaded => _isLoaded;

  /// Whether the last load attempt failed.
  bool get hasError => _hasError;

  /// The underlying [NativeAd] instance — available after [load] succeeds.
  NativeAd? get ad => _ad;

  /// Loads the native ad. Any previously loaded ad is discarded.
  Future<void> load() async {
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
        !GoogleAds.canRequestAds ||
        _isDisposed) {
      notifyListeners();
      return;
    }

    _disposeAd();
    _hasError = false;

    _ad = NativeAd(
      adUnitId: GoogleAds.config.nativeAdUnitId!,
      request: const AdRequest(extras: {"collapsible": "bottom"}),
      nativeTemplateStyle: nativeTemplateStyle ??
          NativeTemplateStyle(templateType: templateType),
      listener: NativeAdListener(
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
        onAdClicked: (_) {
          onClicked?.call();
          if (autoReload) load();
        },
      ),
    );

    await _ad!.load();
  }

  void _disposeAd() {
    _ad?.dispose();
    _ad = null;
    _isLoaded = false;
  }

  @override
  void dispose() {
    _isDisposed = true;
    _disposeAd();
    super.dispose();
  }
}
