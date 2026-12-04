import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'playback_coordinator.dart';

class InlineVideoPlayer extends StatefulWidget {
  const InlineVideoPlayer({
    required this.url,
    this.localPath,
    this.thumbnailUrl,
    this.autoPlay = false,
    super.key,
  });

  final String url;
  final String? localPath;
  final String? thumbnailUrl;
  final bool autoPlay;

  @override
  State<InlineVideoPlayer> createState() => _InlineVideoPlayerState();
}

class _InlineVideoPlayerState extends State<InlineVideoPlayer>
    with WidgetsBindingObserver {
  late final VideoPlayerController _videoController;
  ChewieController? _chewieController;
  Object? _initializationError;
  bool _initialized = false;
  bool _wasPlaying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _videoController = widget.localPath != null
        ? VideoPlayerController.file(File(widget.localPath!))
        : VideoPlayerController.networkUrl(Uri.parse(widget.url));

    _videoController.addListener(_onPlaybackChanged);
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _videoController.initialize();
      if (!mounted) return;

      _chewieController = ChewieController(
        videoPlayerController: _videoController,
        autoPlay: widget.autoPlay,
        playbackSpeeds: const [1.0, 1.5, 2.0],
        looping: false,
        aspectRatio: _videoController.value.aspectRatio > 0
            ? _videoController.value.aspectRatio
            : 16 / 9,
        allowFullScreen: true,
        allowMuting: true,
        showControls: true,
      );

      setState(() => _initialized = true);
    } catch (error) {
      if (mounted) setState(() => _initializationError = error);
    }
  }

  void _onPlaybackChanged() {
    final playing = _videoController.value.isPlaying;
    if (playing && !_wasPlaying) {
      PlaybackCoordinator.instance.claim(_videoController);
    } else if (!playing && _wasPlaying) {
      PlaybackCoordinator.instance.release(_videoController);
    }
    _wasPlaying = playing;
  }

  void _handleVisibility(VisibilityInfo info) {
    if (_chewieController?.isFullScreen == true) return;
    if (info.visibleFraction < 0.35 &&
        _videoController.value.isInitialized &&
        _videoController.value.isPlaying) {
      _videoController.pause();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed &&
        _videoController.value.isInitialized &&
        _videoController.value.isPlaying) {
      _videoController.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _videoController.removeListener(_onPlaybackChanged);
    PlaybackCoordinator.instance.release(_videoController);
    _chewieController?.dispose();
    _videoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return VisibilityDetector(
      key: ObjectKey(this),
      onVisibilityChanged: _handleVisibility,
      child: AnimatedSize(duration: const Duration(milliseconds: 220),
        alignment: Alignment.topCenter,
        child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: _initialized &&
                  _videoController.value.aspectRatio > 0
              ? _videoController.value.aspectRatio
              : 16 / 9,
          child: ColoredBox(
            color: Colors.black,
            child: _initializationError != null
                ? Center(
                    child: Text(
                      'پخش ویدئو ممکن نیست.',
                      style: TextStyle(color: colors.onInverseSurface),
                    ),
                  )
                : !_initialized || _chewieController == null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          if (widget.thumbnailUrl != null)
                            Image.network(
                              widget.thumbnailUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      )
                    : Chewie(controller: _chewieController!),
          ),
        ),
      )),
    );
  }
}
