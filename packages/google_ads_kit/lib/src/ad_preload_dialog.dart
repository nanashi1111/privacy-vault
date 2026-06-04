import 'dart:async';

import 'package:flutter/material.dart';

/// Shows a preload dialog for [duration] before an ad is displayed.
///
/// The dialog contains a circular progress indicator and a message.
/// Returns a [Future] that completes after the duration elapses.
///
/// If the dialog is dismissed early (e.g. by popping the route), the
/// returned future still completes normally.
Future<void> showAdPreloadDialog(
  BuildContext context, {
  Duration duration = const Duration(seconds: 1),
  String message = 'Ad is going to show',
}) {
  final completer = Completer<void>();

  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0xFF0F1115),
    pageBuilder: (dialogContext, _, __) {
      return _AdPreloadDialog(
        duration: duration,
        message: message,
        onComplete: () {
          if (Navigator.of(dialogContext).canPop()) {
            Navigator.of(dialogContext).pop();
          }
          if (!completer.isCompleted) completer.complete();
        },
      );
    },
  ).then((_) {
    // In case the dialog was popped externally.
    if (!completer.isCompleted) completer.complete();
  });

  return completer.future;
}

class _AdPreloadDialog extends StatefulWidget {
  const _AdPreloadDialog({
    required this.duration,
    required this.message,
    required this.onComplete,
  });

  final Duration duration;
  final String message;
  final VoidCallback onComplete;

  @override
  State<_AdPreloadDialog> createState() => _AdPreloadDialogState();
}

class _AdPreloadDialogState extends State<_AdPreloadDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: ColoredBox(
        color: const Color(0xFF0F1115),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return SizedBox(
                    width: 200,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _controller.value,
                        minHeight: 6,
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF3A7BFF),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              DefaultTextStyle(
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.none,
                ),
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
