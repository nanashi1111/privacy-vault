import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_ads_kit/google_ads_kit.dart';

import '../main.dart';
import '../services/analytics_service.dart';
import '../theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const SplashScreen({super.key, required this.onComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );

    _scale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    _controller.forward();

    _runSplash();
  }

  Future<void> _runSplash() async {
    await Future.wait([
      _initAds(),
      Future<void>.delayed(const Duration(milliseconds: 2000)),
    ]);
    final result = await AutoInterstitialManager.instance.showOpenAppOnStart();
    if (result == OpenAppShowResult.shown) {
      AutoInterstitialManager.instance.suppressNextOpenAppShow();
    }
    await Future.delayed(Duration(milliseconds: 200));
    if (mounted) widget.onComplete();
  }

  Future<void> _initAds() async {
    try {
      await Firebase.initializeApp();
      await _initCrashlytics();
      await AnalyticsService.instance.markReady();
      final AdsConfig adsConfig = kDebugMode
          ? AdsConfig.test()
          : AdsConfig(
              bannerAdUnitId: "ca-app-pub-9211831291242531/7979807848",
              interstitialAdUnitId: "ca-app-pub-9211831291242531/8087619053",
              rewardedAdUnitId: "ca-app-pub-9211831291242531/2679379709",
              openAppAdUnitId: "ca-app-pub-9211831291242531/5461455715",
              nativeAdUnitId: "ca-app-pub-9211831291242531/6774537387",
            );
      await GoogleAds.initialize(adsConfig, enabled: true);
      await AutoInterstitialManager.instance.init(
        navigatorKey: rootNavigatorKey,
      );
    } catch (e) {
      debugPrint('[Ads] Initialization failed: $e');
    }
  }

  Future<void> _initCrashlytics() async {
    await FirebaseCrashlytics.instance
        .setCrashlyticsCollectionEnabled(!kDebugMode);
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterError;
    WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      child: SafeArea(
        child: Stack(
          children: [
            Center(
              child: FadeTransition(
                opacity: _fadeIn,
                child: ScaleTransition(
                  scale: _scale,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryContainer,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Image.asset(
                          "assets/images/app_logo.png",
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Calculator',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.onSurface,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 40,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'This process may contain ads',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.onSurfaceVariant,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
