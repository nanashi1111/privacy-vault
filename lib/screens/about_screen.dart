import 'package:flutter/material.dart';
import 'package:google_ads_kit/google_ads_kit.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/screens/webview_screen.dart';
import 'package:calculator_vault/services/analytics_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  final NativeAdController _nativeAdController = NativeAdController(templateType: TemplateType.small);

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView('about');
    _nativeAdController.load();
  }

  @override
  void dispose() {
    _nativeAdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceContainerLowest,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          l.about,
          style: TextStyle(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: const [],
      ),
      body: Column(
        children: [
          // Hero header section
          Container(
            width: double.infinity,
            color: AppTheme.surfaceContainerLowest,
            padding: const EdgeInsets.only(top: 24, bottom: 36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo circle with glow
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withOpacity(0.15),
                        blurRadius: 30,
                        spreadRadius: 8,
                      ),
                      BoxShadow(
                        color: AppTheme.primary.withOpacity(0.08),
                        blurRadius: 60,
                        spreadRadius: 16,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.meeting_room,
                    size: 48,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 20),
                // App name
                Text(
                  'CalcSafe',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                // Version badge pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: colorScheme.onSurface.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: colorScheme.onSurface.withOpacity(0.1),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'v1.0.0',
                    style: TextStyle(
                      color: colorScheme.onSurface.withOpacity(0.7),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Options list
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _AboutOptionTile(
                  icon: Icons.star,
                  label: l.rateUs,
                  onTap: () {
                    launchUrl(
                      Uri.parse(
                          'https://play.google.com/store/apps/details?id=com.bebu.calculator_vault'),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                ),
                _buildDivider(),
                _AboutOptionTile(
                  icon: Icons.policy,
                  label: l.privacyPolicy,
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => WebViewScreen(
                        title: l.privacyPolicy,
                        url: 'https://briggsbriggs78c2sc5-netizen.github.io/calcsafe-legal/privacy_policy.html',
                      ),
                    ));
                  },
                ),
                _buildDivider(),
                _AboutOptionTile(
                  icon: Icons.gavel,
                  label: l.termsOfService,
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => WebViewScreen(
                        title: l.termsOfService,
                        url: 'https://briggsbriggs78c2sc5-netizen.github.io/calcsafe-legal/terms_of_use.html',
                      ),
                    ));
                  },
                ),
              ],
            ),
          ),

          // Footer
          Padding(
            padding: const EdgeInsets.only(bottom: 16, top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l.developedBy,
                  style: TextStyle(
                    color: colorScheme.onSurface.withOpacity(0.5),
                    fontSize: 13,
                  ),
                ),
                Icon(
                  Icons.shield,
                  color: AppTheme.primary,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  'CalcSafe',
                  style: TextStyle(
                    color: AppTheme.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),

          // Native ad
          NativeAdWidget(
            controller: _nativeAdController,
            collapsible: false,
          ),
        ],
      ),
    );
  }

  static Widget _buildDivider() {
    return Divider(
      height: 1,
      thickness: 0.5,
      indent: 56,
      endIndent: 16,
      color: AppTheme.outlineVariant,
    );
  }
}

class _AboutOptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _AboutOptionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: colorScheme.onSurface.withOpacity(0.6),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: colorScheme.onSurface.withOpacity(0.25),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
