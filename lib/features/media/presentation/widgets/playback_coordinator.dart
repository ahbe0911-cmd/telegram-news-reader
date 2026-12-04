import 'dart:async';
import 'package:video_player/video_player.dart';

/// Coordinates the inline players; it does not own their lifecycle.
final class PlaybackCoordinator {
  PlaybackCoordinator._();
  static final instance = PlaybackCoordinator._();
  VideoPlayerController? _active;

  void claim(VideoPlayerController controller) {
    if (identical(_active, controller)) return;
    final previous = _active;
    _active = controller;
    if (previous != null) unawaited(_pause(previous));
  }

  Future<void> pauseActive() async {
    final active = _active;
    if (active != null) await _pause(active);
  }

  void release(VideoPlayerController controller) {
    if (identical(_active, controller)) _active = null;
  }

  Future<void> _pause(VideoPlayerController controller) async {
    try {
      await controller.pause();
    } catch (_) {
      // The former player may have been disposed by a scrolling list.
    }
  }
}
