import 'package:flutter/material.dart';

import 'package:calculator_vault/theme/app_theme.dart';
import 'package:calculator_vault/widgets/app_drawer.dart';
import 'package:google_ads_kit/google_ads_kit.dart';

/// Reusable scaffold that every vault-section screen must use.
///
/// It owns the [Scaffold] (and therefore the [Drawer]) so the hamburger
/// icon always targets the correct scaffold via a [GlobalKey].
class AppScaffold extends StatefulWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.floatingActionButton,
    this.showBackArrow = false,
    this.showBannerAd = true,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool showBackArrow;

  /// Whether to show a small banner ad at the bottom of the screen.
  final bool showBannerAd;

  @override
  State<AppScaffold> createState() => _AppScaffoldState();
}

class _AppScaffoldState extends State<AppScaffold> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final NativeAdController _nativeAdController;

  @override
  void initState() {
    super.initState();
    if (widget.showBannerAd) {
      _nativeAdController = NativeAdController(templateType: TemplateType.small);
      _nativeAdController.addListener(_onAdChanged);
      _nativeAdController.load();
    }
  }

  @override
  void dispose() {
    if (widget.showBannerAd) {
      _nativeAdController.removeListener(_onAdChanged);
      _nativeAdController.dispose();
    }
    super.dispose();
  }

  void _onAdChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Force dependency on Theme so this rebuilds when theme color/mode changes.
    Theme.of(context);
    final bool hasDrawer = !widget.showBackArrow;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.surface,
      drawer: hasDrawer ? const AppDrawer() : null,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        leading: hasDrawer
            ? IconButton(
                icon: Icon(Icons.menu, color: AppTheme.onSurface),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              )
            : IconButton(
                icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
        title: Text(
          widget.title,
          style: AppTheme.appFont(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppTheme.primary,
          ),
        ),
        actions: widget.actions,
      ),
      body: widget.showBannerAd
          ? Column(
              children: [
                Expanded(child: widget.body),
                NativeAdWidget(
                  controller: _nativeAdController,
                  collapsible: false,
                ),
              ],
            )
          : widget.body,
      floatingActionButton: widget.showBannerAd &&
              widget.floatingActionButton != null &&
              GoogleAds.isEnabled && !_nativeAdController.hasError
          ? Padding(
              padding: const EdgeInsets.only(bottom: 120),
              child: widget.floatingActionButton,
            )
          : widget.floatingActionButton,
    );
  }
}
