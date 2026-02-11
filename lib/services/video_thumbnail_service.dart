import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

/// Global concurrency-limited wrapper around `video_thumbnail`.
///
/// Each `MediaMetadataRetriever` instance the plugin creates holds a native
/// codec handle. With many videos visible at once (grid scroll) the plugin
/// fan-outs unbounded; Android's finalizer can't release MMRs fast enough and
/// kills the process with `MediaMetadataRetriever.finalize() timed out after
/// 15 seconds`. A small semaphore prevents that fan-out at the source.
class VideoThumbnailService {
  VideoThumbnailService._();

  static const _maxConcurrent = 3;
  static int _inFlight = 0;
  static final Queue<Completer<void>> _waiting = Queue<Completer<void>>();

  /// Generate a JPEG thumbnail for [videoPath]. Calls past the concurrency
  /// cap queue and run as slots free up. Returns null on plugin failure.
  static Future<Uint8List?> generate({
    required String videoPath,
    int maxWidth = 200,
    int quality = 50,
  }) async {
    await _acquire();
    try {
      return await VideoThumbnail.thumbnailData(
        video: videoPath,
        imageFormat: ImageFormat.JPEG,
        maxWidth: maxWidth,
        quality: quality,
      );
    } catch (_) {
      return null;
    } finally {
      _release();
    }
  }

  static Future<void> _acquire() {
    if (_inFlight < _maxConcurrent) {
      _inFlight++;
      return Future.value();
    }
    final c = Completer<void>();
    _waiting.add(c);
    return c.future;
  }

  static void _release() {
    if (_waiting.isNotEmpty) {
      _waiting.removeFirst().complete();
    } else {
      _inFlight--;
    }
  }
}
