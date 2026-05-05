import 'dart:io';

import 'package:flutter/material.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/intruder_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';

/// Displays captured intruder selfies in a grid.
class IntruderSelfieScreen extends StatefulWidget {
  const IntruderSelfieScreen({super.key});

  @override
  State<IntruderSelfieScreen> createState() => _IntruderSelfieScreenState();
}

class _IntruderSelfieScreenState extends State<IntruderSelfieScreen> {
  List<File> _selfies = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSelfies();
  }

  Future<void> _loadSelfies() async {
    final files = await IntruderService.getSelfies();
    if (mounted) {
      setState(() {
        _selfies = files;
        _loading = false;
      });
    }
  }

  /// Extract timestamp from filename like "intruder_1234567890.jpg"
  DateTime? _parseTimestamp(File file) {
    final name = file.path.split('/').last.split('\\').last;
    final match = RegExp(r'intruder_(\d+)\.jpg').firstMatch(name);
    if (match == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(int.parse(match.group(1)!));
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final month = months[dt.month - 1];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final amPm = dt.hour < 12 ? 'AM' : 'PM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '$month ${dt.day}, ${dt.year} $hour:$min $amPm';
  }

  Future<void> _deleteAll() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.deleteAllSelfies,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          l.deleteAllSelfiesConfirm,
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 13,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel,
                style: AppTheme.appFont(
                    color: AppTheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.deleteAll,
                style: AppTheme.appFont(
                    color: AppTheme.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await IntruderService.deleteAllSelfies();
      await _loadSelfies();
    }
  }

  Future<void> _deleteSingle(File file) async {
    await IntruderService.deleteSelfie(file);
    await _loadSelfies();
  }

  void _openFullscreen(File file) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullscreenSelfie(
          file: file,
          date: _parseTimestamp(file),
          onDelete: () async {
            await _deleteSingle(file);
            if (mounted) Navigator.pop(context);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          l.intruderSelfies,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (_selfies.isNotEmpty)
            IconButton(
              icon: Icon(Icons.delete_sweep, color: AppTheme.error),
              onPressed: _deleteAll,
              tooltip: l.deleteAll,
            ),
        ],
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : _selfies.isEmpty
              ? _buildEmpty()
              : _buildGrid(),
    );
  }

  Widget _buildEmpty() {
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppTheme.primary.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.camera_front,
                  size: 44, color: AppTheme.primary),
            ),
            const SizedBox(height: 28),
            Text(
              l.noIntruderSelfies,
              style: AppTheme.appFont(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l.intruderSelfieEmptyDesc,
              style: AppTheme.appFont(
                fontSize: 13,
                height: 1.5,
                color: AppTheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.75,
      ),
      itemCount: _selfies.length,
      itemBuilder: (context, index) {
        final file = _selfies[index];
        final date = _parseTimestamp(file);
        return _buildSelfieCard(file, date);
      },
    );
  }

  Widget _buildSelfieCard(File file, DateTime? date) {
    return GestureDetector(
      onTap: () => _openFullscreen(file),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Image.file(
                file,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child:
                      Icon(Icons.broken_image, color: AppTheme.error, size: 32),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              color: AppTheme.surfaceContainerHigh,
              child: Row(
                children: [
                  Icon(Icons.access_time,
                      size: 13, color: AppTheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      date != null ? _formatDate(date) : 'Unknown',
                      style: AppTheme.appFont(
                        fontSize: 11,
                        color: AppTheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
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

// ── Fullscreen selfie viewer ──────────────────────────────────────────────

class _FullscreenSelfie extends StatelessWidget {
  final File file;
  final DateTime? date;
  final VoidCallback onDelete;

  const _FullscreenSelfie({
    required this.file,
    required this.date,
    required this.onDelete,
  });

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final month = months[dt.month - 1];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final amPm = dt.hour < 12 ? 'AM' : 'PM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '$month ${dt.day}, ${dt.year} $hour:$min $amPm';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          date != null ? _formatDate(date!) : l.intruderSelfieTitle,
          style: AppTheme.appFont(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.delete_outline, color: AppTheme.error),
            onPressed: onDelete,
            tooltip: l.delete,
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 5.0,
          child: Image.file(
            file,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Icon(
              Icons.broken_image,
              color: AppTheme.error,
              size: 64,
            ),
          ),
        ),
      ),
    );
  }
}
