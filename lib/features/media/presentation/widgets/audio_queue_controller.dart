import 'dart:async';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'playback_coordinator.dart';

final audioQueueProvider = Provider.autoDispose<AudioQueueController>((ref) {
  final controller = AudioQueueController();
  ref.onDispose(controller.dispose);
  return controller;
});

class AudioTrack {
  const AudioTrack({required this.id, required this.title, required this.url, this.localPath, this.mimeType});
  final String id, title, url;
  final String? localPath, mimeType;
}

/// Holds one player for the shell instead of a controller for each card.
/// The queue survives navigation between tabs, not logout or app termination.
class AudioQueueController extends ChangeNotifier with WidgetsBindingObserver {
  AudioQueueController() { WidgetsBinding.instance.addObserver(this); }
  final _queue = <AudioTrack>[];
  List<AudioTrack> get tracks => List.unmodifiable(_queue);
  int _index = -1;
  int get index => _index;
  AudioTrack? get current => _index >= 0 && _index < _queue.length ? _queue[_index] : null;
  VideoPlayerController? _player;
  bool loading = false;
  String? error;
  int _generation = 0;
  bool _closed = false;
  bool _wasPlaying = false;
  bool _foreground = true;
  bool _completed = false;

  bool get playing => _player?.value.isPlaying ?? false;
  Duration get duration => _player?.value.duration ?? Duration.zero;
  Duration get position => _player?.value.position ?? Duration.zero;

  int _add(AudioTrack track) {
    final existing = _queue.indexWhere((t) => t.id == track.id);
    if (existing >= 0) { _queue[existing] = track; return existing; }
    _queue.add(track);
    return _queue.length - 1;
  }

  void enqueue(AudioTrack track) {
    if (_closed) return;
    _add(track);
    notifyListeners();
  }

  Future<void> playTrack(AudioTrack track) async {
    if (_closed) return;
    final target = _add(track);
    if (_index == target && _player?.value.isInitialized == true) {
      await toggle(forcePlay: true);
      return;
    }
    await select(target);
  }

  Future<void> select(int index) async {
    if (_closed || index < 0 || index >= _queue.length) return;
    final token = ++_generation;
    final old = _player;
    _player = null;
    _index = index;
    loading = true;
    error = null;
    _wasPlaying = false;
    _completed = false;
    notifyListeners();
    try {
      if (old != null) {
        old.removeListener(_onChanged);
        PlaybackCoordinator.instance.release(old);
        await old.dispose();
      }
      if (_closed || token != _generation) return;
      final track = _queue[index];
      final player = track.localPath != null
        ? VideoPlayerController.file(File(track.localPath!))
        : VideoPlayerController.networkUrl(Uri.parse(track.url));
      _player = player;
      player.addListener(_onChanged);
      await player.initialize();
      if (_closed || token != _generation || !identical(player, _player)) return;
      loading = false;
      notifyListeners();
      if (_foreground) await player.play();
    } catch (_) {
      if (_closed || token != _generation) return;
      loading = false;
      error = 'پخش این فایل ممکن نیست.';
      notifyListeners();
    }
  }

  void _onChanged() {
    final player = _player;
    if (_closed || player == null) return;
    final value = player.value;
    if (value.isPlaying && !_wasPlaying) {
      PlaybackCoordinator.instance.claim(player);
    } else if (!value.isPlaying && _wasPlaying) {
      PlaybackCoordinator.instance.release(player);
    }
    _wasPlaying = value.isPlaying;
    if (value.hasError) {
      error = 'پخش این فایل ممکن نیست.';
      loading = false;
    }
    if (!_completed && value.isCompleted && value.isInitialized && _index + 1 < _queue.length) {
      _completed = true;
      final generation = _generation;
      scheduleMicrotask(() { if (!_closed && generation == _generation && _foreground) unawaited(select(_index + 1)); });
    }
    notifyListeners();
  }

  Future<void> toggle({bool forcePlay = false}) async {
    if (_closed || loading) return;
    final player = _player;
    if (player == null || !player.value.isInitialized || error != null) {
      if (_queue.isNotEmpty) await select(_index < 0 ? 0 : _index);
      return;
    }
    try {
      if (player.value.isPlaying) { if (!forcePlay) await player.pause(); }
      else { if (player.value.isCompleted) await player.seekTo(Duration.zero); if (_foreground) await player.play(); }
    } catch (_) {
      if (!_closed) { error = 'پخش این فایل ممکن نیست.'; notifyListeners(); }
    }
  }

  Future<void> seek(double fraction) async {
    final player = _player;
    if (player == null || !player.value.isInitialized) return;
    await player.seekTo(Duration(milliseconds: (duration.inMilliseconds * fraction.clamp(0, 1)).round()));
  }

  Future<void> next() => select(_index + 1);
  Future<void> previous() => select(_index - 1);

  Future<void> clear() async {
    ++_generation;
    final player = _player;
    _player = null;
    _index = -1;
    _queue.clear();
    loading = false;
    error = null;
    _wasPlaying = false;
    if (!_closed) notifyListeners();
    if (player != null) {
      player.removeListener(_onChanged);
      PlaybackCoordinator.instance.release(player);
      await player.dispose();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    final player = _player;
    if (!_foreground && player != null && player.value.isPlaying) unawaited(player.pause());
  }

  @override
  void dispose() {
    _closed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(clear());
    super.dispose();
  }
}
