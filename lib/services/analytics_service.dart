import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Thin wrapper around [FirebaseAnalytics] so feature code can log events
/// without worrying about whether Firebase has been initialized yet. Calls
/// made before [markReady] are dropped rather than thrown.
class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  bool _ready = false;
  FirebaseAnalytics? _analytics;

  FirebaseAnalytics? get analytics => _analytics;

  /// Call once after [Firebase.initializeApp]. Collection is disabled in
  /// debug builds so dev sessions don't pollute production metrics.
  Future<void> markReady() async {
    if (_ready) return;
    _analytics = FirebaseAnalytics.instance;
    await _analytics!.setAnalyticsCollectionEnabled(!kDebugMode);
    _ready = true;
  }

  Future<void> logScreenView(String screenName) async {
    if (!_ready) return;
    try {
      await _analytics!.logScreenView(screenName: screenName);
    } catch (e) {
      debugPrint('[Analytics] logScreenView($screenName) failed: $e');
    }
  }

  /// Log a feature interaction — e.g. `logFeatureUse('import_files')`.
  Future<void> logFeatureUse(String feature,
      {Map<String, Object>? parameters}) async {
    if (!_ready) return;
    try {
      await _analytics!.logEvent(
        name: 'feature_use',
        parameters: {
          'feature': feature,
          if (parameters != null) ...parameters,
        },
      );
    } catch (e) {
      debugPrint('[Analytics] logFeatureUse($feature) failed: $e');
    }
  }
}
