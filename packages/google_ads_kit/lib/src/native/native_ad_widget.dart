import 'package:flutter/material.dart';
import 'package:google_ads_kit/src/config/google_ads.dart';
import 'package:google_ads_kit/src/native/native_ad_controller.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Displays a native advanced ad managed by a [NativeAdController].
///
/// While the ad is loading, shows a shimmer placeholder that can be
/// collapsed by the user. Once loaded, renders the native ad view.
///
/// ```dart
/// NativeAdWidget(controller: _nativeAdController)
/// ```
///
/// Customise the shimmer height or hide the collapse button:
/// ```dart
/// NativeAdWidget(
///   controller: _nativeAdController,
///   height: 300,
///   collapsible: false,
/// )
/// ```
class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({
    super.key,
    required this.controller,
    this.collapsible = true,
  });

  /// The controller that owns and loads the ad.
  final NativeAdController controller;

  /// Height of the ad container (used for both shimmer and ad).
  ///
  /// If not specified, defaults based on the controller's template type:
  /// - [TemplateType.small]: 90 (recommended range: 90–200)
  /// - [TemplateType.medium]: 350 (recommended range: 320–400)
  // final double? height;

  /// Height when collapsed — shows the ad clipped to a banner-like strip.
  // final double collapsedHeight;

  /// Whether the widget can be collapsed while loading or after load.
  final bool collapsible;

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget>
    with SingleTickerProviderStateMixin {
  bool _collapsed = false;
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

  BoxConstraints get _adConstraints {
    if (_collapsed) {
      return const BoxConstraints(
        minWidth: 320,
        maxWidth: 400,
        maxHeight: 120,
      );
    }
    final maxH = widget.controller.templateType == TemplateType.small ? 120.0 : 400.0;
    return BoxConstraints(
      minWidth: 320,
      maxWidth: 400,
      maxHeight: maxH,
    );
  }

  void _toggleCollapsed() {
    setState(() => _collapsed = !_collapsed);
    final newType = _collapsed ? TemplateType.small : TemplateType.medium;
    if (widget.controller.templateType != newType) {
      widget.controller.templateType = newType;
      widget.controller.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!GoogleAds.isEnabled || !GoogleAds.canRequestAds) {
      return const SizedBox.shrink();
    }

    final controller = widget.controller;
    final constraints = _adConstraints;

    if (controller.hasError) return const SizedBox.shrink();

    if (!controller.isLoaded || controller.ad == null) {
      return _buildShimmerPlaceholder(context, constraints.maxHeight);
    }

    return _buildAdContainer(context, controller.ad!);
  }

  Widget _buildShimmerPlaceholder(BuildContext context, double adHeight) {
    final isSmall = widget.controller.templateType == TemplateType.small;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.collapsible) _buildCollapseButton(context),
        AnimatedBuilder(
          animation: _shimmerController,
          builder: (context, child) {
            return Container(
              width: double.infinity,
              height: adHeight,
              clipBehavior: Clip.hardEdge,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon + headline row
                      Row(
                        children: [
                          _ShimmerBox(
                            width: 40,
                            height: 40,
                            borderRadius: 8,
                            animation: _shimmerController,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _ShimmerBox(
                                  width: double.infinity,
                                  height: 14,
                                  borderRadius: 4,
                                  animation: _shimmerController,
                                ),
                                const SizedBox(height: 6),
                                _ShimmerBox(
                                  width: 120,
                                  height: 10,
                                  borderRadius: 4,
                                  animation: _shimmerController,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (!isSmall) ...[
                        const SizedBox(height: 12),
                        // Body text lines
                        _ShimmerBox(
                          width: double.infinity,
                          height: 10,
                          borderRadius: 4,
                          animation: _shimmerController,
                        ),
                        const SizedBox(height: 6),
                        _ShimmerBox(
                          width: 200,
                          height: 10,
                          borderRadius: 4,
                          animation: _shimmerController,
                        ),
                        const SizedBox(height: 12),
                        // Media placeholder
                        Expanded(
                          child: _ShimmerBox(
                            width: double.infinity,
                            height: double.infinity,
                            borderRadius: 8,
                            animation: _shimmerController,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // CTA button placeholder
                        _ShimmerBox(
                          width: double.infinity,
                          height: 40,
                          borderRadius: 8,
                          animation: _shimmerController,
                        ),
                      ] else ...[
                        const SizedBox(height: 10),
                        // CTA button placeholder
                        _ShimmerBox(
                          width: double.infinity,
                          height: 30,
                          borderRadius: 8,
                          animation: _shimmerController,
                        ),
                      ],
                    ],
                  ),
                  Center(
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
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAdContainer(BuildContext context, NativeAd ad) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.collapsible) _buildCollapseButton(context),
        SizedBox(
          width: double.infinity,
          height: widget.controller.templateType == TemplateType.small ? 120 : 320,
          child: AdWidget(ad: ad),
        ),
      ],
    );
  }

  Widget _buildCollapseButton(BuildContext context) {
    return GestureDetector(
      onTap: _toggleCollapsed,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).dividerColor,
              width: 0.5,
            ),
          ),
        ),
        child: Icon(
          _collapsed ? Icons.expand_less : Icons.expand_more,
          size: 18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ShimmerBox extends StatelessWidget {
  const _ShimmerBox({
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.animation,
  });

  final double width;
  final double height;
  final double borderRadius;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        isDark ? const Color(0xFF2A2A2A) : const Color(0xFFE0E0E0);
    final highlightColor =
        isDark ? const Color(0xFF3A3A3A) : const Color(0xFFF5F5F5);

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [baseColor, highlightColor, baseColor],
              stops: [
                _clamp(animation.value - 0.3),
                animation.value,
                _clamp(animation.value + 0.3),
              ],
            ),
          ),
        );
      },
    );
  }

  double _clamp(double value) => value.clamp(0.0, 1.0);
}
