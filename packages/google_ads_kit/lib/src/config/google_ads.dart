import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_ads_kit/src/config/ads_config.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Entry point for initializing the ads SDK.
///
/// Call [GoogleAds.initialize] once at app startup (typically in `main.dart`)
/// before any ad widgets or controllers are used.
///
/// ```dart
/// await GoogleAds.initialize(AdsConfig.test());
/// ```
class GoogleAds {
  GoogleAds._();

  static AdsConfig? _config;
  static bool _initialized = false;
  static bool _canRequestAds = false;

  /// Whether ads are enabled globally.
  ///
  /// When `false`, ad widgets render as empty space (`SizedBox.shrink()`)
  /// and ad controllers skip loading and showing.
  /// Can be updated at runtime.
  static bool isEnabled = true;

  /// Returns the current [AdsConfig], or throws if [initialize] was not called.
  static AdsConfig get config {
    assert(_config != null, 'GoogleAds.initialize() must be called before using ads.');
    return _config!;
  }

  /// Whether the SDK has been successfully initialized.
  static bool get isInitialized => _initialized;

  /// Whether the user has provided enough consent (or is in a non-regulated
  /// region) for ads to be requested. Updated by [initialize] and any
  /// subsequent call to [refreshCanRequestAds] or [showPrivacyOptionsForm].
  ///
  /// All ad load/show paths in this package check this before contacting AdMob.
  static bool get canRequestAds => _canRequestAds;

  /// Initializes UMP consent gathering and the Google Mobile Ads SDK.
  ///
  /// Set [enabled] to `false` to disable all ads globally. When disabled,
  /// ad widgets are hidden and controllers skip loading/showing.
  ///
  /// Set [requestConsent] to `false` to skip UMP consent gathering entirely
  /// (e.g. for non-AdMob deployments). When skipped, [canRequestAds] is set
  /// to `true`.
  ///
  /// Pass [consentDebugSettings] to force a particular geography or use
  /// test device IDs while developing the consent UI. Pass
  /// [tagForUnderAgeOfConsent] when targeting users under the age of consent.
  ///
  /// Must be awaited before any ad is loaded or displayed.
  /// Safe to call multiple times — subsequent calls are no-ops.
  static Future<void> initialize(
    AdsConfig config, {
    bool enabled = true,
    bool requestConsent = true,
    ConsentDebugSettings? consentDebugSettings,
    bool tagForUnderAgeOfConsent = false,
  }) async {
    isEnabled = enabled;
    if (_initialized) return;
    _config = config;

    if (requestConsent) {
      await _gatherConsent(
        debugSettings: consentDebugSettings,
        tagForUnderAgeOfConsent: tagForUnderAgeOfConsent,
      );
    } else {
      _canRequestAds = true;
    }

    await MobileAds.instance.initialize();
    _initialized = true;
  }

  static Future<void> _gatherConsent({
    ConsentDebugSettings? debugSettings,
    bool tagForUnderAgeOfConsent = false,
  }) async {
    final params = ConsentRequestParameters(
      consentDebugSettings: debugSettings,
      tagForUnderAgeOfConsent: tagForUnderAgeOfConsent,
    );

    final completer = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () async {
        try {
          await _loadAndShowConsentFormIfRequired();
        } catch (e) {
          debugPrint('[GoogleAds] consent form error: $e');
        }
        if (!completer.isCompleted) completer.complete();
      },
      (FormError error) {
        debugPrint(
          '[GoogleAds] consent info update failed: '
          '${error.errorCode} ${error.message}',
        );
        if (!completer.isCompleted) completer.complete();
      },
    );

    await completer.future;
    await refreshCanRequestAds();
  }

  static Future<void> _loadAndShowConsentFormIfRequired() async {
    final completer = Completer<void>();
    unawaited(
      ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {
        if (error != null) {
          debugPrint(
            '[GoogleAds] consent form dismissed with error: '
            '${error.errorCode} ${error.message}',
          );
        }
        if (!completer.isCompleted) completer.complete();
      }),
    );
    await completer.future;
  }

  /// Refreshes the cached [canRequestAds] value from the UMP SDK.
  /// Call after the user changes their consent choices.
  static Future<void> refreshCanRequestAds() async {
    try {
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
    } catch (e) {
      debugPrint('[GoogleAds] canRequestAds() failed: $e');
      _canRequestAds = false;
    }
  }

  /// Whether a "Privacy Options" entry point (e.g. settings menu item) must
  /// be exposed to the user. Required by IAB TCF in regulated geographies.
  static Future<bool> isPrivacyOptionsRequired() async {
    final status =
        await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
    return status == PrivacyOptionsRequirementStatus.required;
  }

  /// Presents the privacy options form so the user can change their consent.
  /// Call from a "Privacy Options" menu entry.
  static Future<void> showPrivacyOptionsForm() async {
    final completer = Completer<void>();
    unawaited(
      ConsentForm.showPrivacyOptionsForm((FormError? error) {
        if (error != null) {
          debugPrint(
            '[GoogleAds] privacy options form error: '
            '${error.errorCode} ${error.message}',
          );
        }
        if (!completer.isCompleted) completer.complete();
      }),
    );
    await completer.future;
    await refreshCanRequestAds();
  }

  /// Resets consent state. Intended for development/testing only.
  static Future<void> resetConsent() async {
    await ConsentInformation.instance.reset();
    _canRequestAds = false;
  }

  /// Optional: update ad request targeting at runtime (e.g., after consent).
  ///
  /// Pass a pre-built [RequestConfiguration] to update targeting globally.
  static Future<void> updateRequestConfiguration(
    RequestConfiguration requestConfiguration,
  ) async {
    await MobileAds.instance.updateRequestConfiguration(requestConfiguration);
  }
}
