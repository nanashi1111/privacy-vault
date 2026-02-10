import 'package:flutter/services.dart';

/// Represents a media file on the device (from MediaStore).
class DeviceMediaFile {
  final int id;
  final String name;
  final String path;
  final int size;
  final int date; // epoch seconds
  final String mimeType;
  final String mediaType; // image, video, audio, other

  const DeviceMediaFile({
    required this.id,
    required this.name,
    required this.path,
    required this.size,
    required this.date,
    required this.mimeType,
    required this.mediaType,
  });

  String get sizeLabel {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  bool get isImage => mediaType == 'image';
  bool get isVideo => mediaType == 'video';
  bool get isAudio => mediaType == 'audio';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceMediaFile && other.path == path);

  @override
  int get hashCode => path.hashCode;
}

/// Service for querying and managing device media files via platform channel.
class MediaService {
  MediaService._();

  static const _channel = MethodChannel('com.bebu.media_channel');

  /// Query device media files from MediaStore.
  /// [type] can be 'all', 'images', 'videos', or 'audio'.
  static Future<List<DeviceMediaFile>> getMediaFiles(
      {String type = 'all'}) async {
    try {
      final List<dynamic> result =
          await _channel.invokeMethod('getMediaFiles', {'type': type});
      return result.map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        return DeviceMediaFile(
          id: (map['id'] as num).toInt(),
          name: map['name'] as String,
          path: map['path'] as String,
          size: (map['size'] as num).toInt(),
          date: (map['date'] as num).toInt(),
          mimeType: map['mimeType'] as String,
          mediaType: map['mediaType'] as String,
        );
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Scan a file so it appears in the device gallery / file manager.
  static Future<bool> scanFile(String path) async {
    try {
      final result =
          await _channel.invokeMethod<bool>('scanFile', {'path': path});
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Delete a file from the device and remove it from MediaStore.
  static Future<bool> deleteFile(String path) async {
    try {
      final result =
          await _channel.invokeMethod<bool>('deleteFile', {'path': path});
      return result ?? false;
    } catch (e) {
      return false;
    }
  }
}
