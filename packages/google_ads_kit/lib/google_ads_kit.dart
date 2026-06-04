/// google_ads_kit
///
/// A Flutter package for managing Google AdMob banner, interstitial,
/// and rewarded video ads with a clean, easy-to-integrate API.
library google_ads_kit;

// ── Ad preload dialog ─────────────────────────────────────────────────────
export 'package:google_ads_kit/src/ad_preload_dialog.dart';

// ── Config & initializer ───────────────────────────────────────────────────
export 'package:google_ads_kit/src/config/ads_config.dart';
export 'package:google_ads_kit/src/config/google_ads.dart';

// ── Banner ads ─────────────────────────────────────────────────────────────
export 'package:google_ads_kit/src/banner/banner_ad_controller.dart';
export 'package:google_ads_kit/src/banner/banner_ad_widget.dart';

// ── Interstitial ads ───────────────────────────────────────────────────────
export 'package:google_ads_kit/src/interstitial/interstitial_ad_controller.dart';

// ── Rewarded video ads ─────────────────────────────────────────────────────
export 'package:google_ads_kit/src/rewarded/rewarded_ad_controller.dart';
export 'package:google_ads_kit/src/rewarded/rewarded_interstitial_ad_controller.dart';

// ── Native advanced ads ────────────────────────────────────────────────────
export 'package:google_ads_kit/src/native/native_ad_controller.dart';
export 'package:google_ads_kit/src/native/native_ad_widget.dart';
export 'package:google_mobile_ads/google_mobile_ads.dart'
    show TemplateType, NativeTemplateStyle, NativeTemplateTextStyle, NativeTemplateFontStyle;

// ── App open ads ──────────────────────────────────────────────────────────
export 'package:google_ads_kit/src/open_app/open_app_ad_controller.dart';

// ── Auto interstitial manager & observer ──────────────────────────────────
export 'package:google_ads_kit/src/auto_interstitial_manager.dart';
