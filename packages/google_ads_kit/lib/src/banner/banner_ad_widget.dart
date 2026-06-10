import 'package:flutter/material.dart';
import 'package:google_ads_kit/src/banner/banner_ad_controller.dart';
import 'package:google_ads_kit/src/config/google_ads.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Displays a banner ad managed by a [BannerAdController].
///
/// Shows a shimmer loading placeholder while the ad is loading,
/// then displays the ad once ready.
///
/// Basic usage:
/// ```dart
/// BannerAdWidget(controller: _bannerController)
/// ```
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({
    super.key,
    required this.controller,
  });

  /// The controller that owns and loads the ad.
  final BannerAdController controller;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _shimmerController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  double _shimmerHeight(BuildContext context) {
    // if (widget.controller.collapsible != null) {
    //   // Collapsible banners expand to roughly half the screen height.
    //   return MediaQuery.sizeOf(context).height * 0.5;
    // }
    switch (widget.controller.size) {
      case BannerSize.banner:
        return 50;
      case BannerSize.largeBanner:
        return 100;
      case BannerSize.mediumRectangle:
        return 250;
      case BannerSize.adaptiveBanner:
        return 60;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!GoogleAds.isEnabled || !GoogleAds.canRequestAds) {
      return const SizedBox.shrink();
    }

    // SDK still initializing — show shimmer placeholder.
    if (!GoogleAds.isInitialized) {
      return _buildShimmer(context, _shimmerHeight(context));
    }

    final controller = widget.controller;

    if (controller.hasError) return const SizedBox.shrink();

    if (!controller.isLoaded || controller.ad == null) {
      return _buildShimmer(context, _shimmerHeight(context));
    }

    final ad = controller.ad!;
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }

  Widget _buildShimmer(BuildContext context, double height) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        isDark ? const Color(0xFF2A2A2A) : const Color(0xFFE0E0E0);
    final highlightColor =
        isDark ? const Color(0xFF3A3A3A) : const Color(0xFFF5F5F5);

    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, _) {
        final v = _shimmerController.value;
        return Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [baseColor, highlightColor, baseColor],
              stops: [
                (v - 0.3).clamp(0.0, 1.0),
                v,
                (v + 0.3).clamp(0.0, 1.0),
              ],
            ),
          ),
          child: Center(
            child: Text(
              'Ad is loading',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurfaceVariant
                        .withValues(alpha: 0.6),
                  ),
            ),
          ),
        );
      },
    );
  }
}
