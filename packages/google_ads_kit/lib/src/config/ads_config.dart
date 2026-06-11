/// Configuration for Google AdMob ad unit IDs.
///
/// Pass an instance of [AdsConfig] to [GoogleAds.initialize] before showing any ads.
/// Use [AdsConfig.test()] during development to use Google's official test ad IDs.
class AdsConfig {
  /// Creates an [AdsConfig] with production ad unit IDs.
  const AdsConfig({
    required this.bannerAdUnitId,
    required this.interstitialAdUnitId,
    required this.rewardedAdUnitId,
    this.rewardedInterstitialAdUnitId,
    this.nativeAdUnitId,
    this.openAppAdUnitId,
  });

  /// Convenience constructor that uses Google's official test ad unit IDs.
  ///
  /// Always use this during development to avoid policy violations.
  factory AdsConfig.test() {
    return const AdsConfig(
      bannerAdUnitId: _testBannerId,
      interstitialAdUnitId: _testInterstitialId,
      rewardedAdUnitId: _testRewardedId,
      rewardedInterstitialAdUnitId: _testRewardedInterstitialId,
      nativeAdUnitId: _testNativeAdvancedId,
      openAppAdUnitId: _testOpenAppId,
    );
  }

  /// The ad unit ID for banner ads.
  final String bannerAdUnitId;

  /// The ad unit ID for interstitial (full-screen) ads.
  final String interstitialAdUnitId;

  /// The ad unit ID for rewarded video ads.
  final String rewardedAdUnitId;

  /// The ad unit ID for rewarded interstitial ads (optional).
  final String? rewardedInterstitialAdUnitId;

  /// The ad unit ID for native advanced ads (optional).
  final String? nativeAdUnitId;

  /// The ad unit ID for app open ads (optional).
  final String? openAppAdUnitId;

  // --- Google Test Ad Unit IDs ---
  static const String _testBannerId =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _testInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testRewardedInterstitialId =
      'ca-app-pub-3940256099942544/6978759866';
  static const String _testNativeAdvancedId =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _testOpenAppId =
      'ca-app-pub-3940256099942544/9257395921';
}
