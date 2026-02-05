import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import 'settings_service.dart';
import 'vault_path_service.dart';

/// Tracks wrong password attempts and silently captures intruder selfies
/// using the front camera — no UI, no preview, no shutter sound.
///
/// Selfies are stored as plain JPEGs in `.vault_data/intruder_selfies/`
/// (not encrypted — they must be viewable even before unlock).
class IntruderService {
  IntruderService._();

  static int _wrongAttempts = 0;
  static bool _capturing = false;

  /// Current wrong attempt count this session.
  static int get wrongAttempts => _wrongAttempts;

  /// Reset the counter (call after successful unlock).
  static void resetAttempts() {
    _wrongAttempts = 0;
  }

  /// Record a wrong password attempt.
  ///
  /// Returns `true` if max attempts have been reached.
  /// Silently captures a selfie if the intruder-selfie setting is enabled.
  /// Logs a break-in alert if that setting is enabled.
  static Future<bool> recordWrongAttempt() async {
    _wrongAttempts++;

    // Capture selfie silently if enabled (fire-and-forget, don't block)
    if (SettingsService.getBool('intruderSelfie') && !_capturing) {
      _captureSilentSelfie(); // intentionally not awaited
    }

    // Log break-in alert if enabled
    if (SettingsService.getBool('breakInAlert')) {
      _logBreakInAttempt();
    }

    // Check max attempts
    final max = SettingsService.getInt('wrongPasswordMaxAttempts');
    return _wrongAttempts >= max;
  }

  // ── Break-in alert log ───────────────────────────────────────────────

  /// Log a break-in attempt with timestamp.
  static Future<void> _logBreakInAttempt() async {
    try {
      final vaultDir = await VaultPathService.getVaultDir();
      final logFile = File('${vaultDir.path}/breakin_log.txt');
      final parent = logFile.parent;
      if (!await parent.exists()) await parent.create(recursive: true);
      final timestamp = DateTime.now().toIso8601String();
      await logFile.writeAsString(
        '$timestamp\n',
        mode: FileMode.append,
      );
    } catch (e) {
      debugPrint('IntruderService: break-in log failed → $e');
    }
  }

  /// Get unread break-in alerts (returns timestamps since last check).
  /// Clears the log after reading.
  static Future<List<DateTime>> getAndClearBreakInAlerts() async {
    try {
      final vaultDir = await VaultPathService.getVaultDir();
      final logFile = File('${vaultDir.path}/breakin_log.txt');
      if (!await logFile.exists()) return [];
      final content = await logFile.readAsString();
      if (content.trim().isEmpty) return [];
      final timestamps = content
          .trim()
          .split('\n')
          .where((l) => l.isNotEmpty)
          .map((l) => DateTime.tryParse(l))
          .whereType<DateTime>()
          .toList();
      // Clear the log
      await logFile.writeAsString('');
      return timestamps;
    } catch (_) {
      return [];
    }
  }

  // ── Silent selfie capture ─────────────────────────────────────────────

  static Future<void> _captureSilentSelfie() async {
    if (_capturing) return;
    _capturing = true;

    CameraController? controller;
    try {
      // Find front camera
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first, // fallback to any camera
      );

      // Initialize at low resolution for speed
      controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await controller.initialize();

      // Brief delay to let the sensor adjust exposure/focus
      await Future.delayed(const Duration(milliseconds: 500));

      // Capture silently
      final xFile = await controller.takePicture();

      // Save to intruder selfies directory
      final dir = await _selfieDir();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final dest = File('${dir.path}/intruder_$timestamp.jpg');
      await File(xFile.path).copy(dest.path);

      // Clean up temp file
      try {
        await File(xFile.path).delete();
      } catch (_) {}

      debugPrint('IntruderService: silent selfie saved → ${dest.path}');
    } catch (e) {
      debugPrint('IntruderService: silent capture failed → $e');
    } finally {
      await controller?.dispose();
      _capturing = false;
    }
  }

  // ── Selfie directory ──────────────────────────────────────────────────

  static Future<Directory> _selfieDir() async {
    final vaultDir = await VaultPathService.getVaultDir();
    final dir = Directory('${vaultDir.path}/intruder_selfies');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  // ── Query selfies ────────────────────────────────────────────────────

  /// List all captured intruder selfie files, newest first.
  static Future<List<File>> getSelfies() async {
    final dir = await _selfieDir();
    if (!await dir.exists()) return [];

    final files = await dir
        .list()
        .where((e) => e is File && e.path.endsWith('.jpg'))
        .cast<File>()
        .toList();

    // Sort newest first (filename contains timestamp)
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  /// Delete a single selfie.
  static Future<void> deleteSelfie(File file) async {
    if (await file.exists()) await file.delete();
  }

  /// Delete all selfies.
  static Future<void> deleteAllSelfies() async {
    final files = await getSelfies();
    for (final f in files) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }
}
