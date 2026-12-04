import 'package:flutter/material.dart';
import 'audio_queue_controller.dart';
import 'save_to_device_button.dart';
import '../../../../core/formatters/persian_news_date.dart';

class AudioMiniPlayer extends StatelessWidget {
  const AudioMiniPlayer({required this.controller, super.key});
  final AudioQueueController controller;
  String _clock(Duration d) => PersianNewsDate.digits('${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}');

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: controller, builder: (context, _) {
    if (controller.tracks.isEmpty) return const SizedBox.shrink();
    final track = controller.current;
    final total = controller.duration.inMilliseconds;
    final progress = total == 0 ? 0.0 : (controller.position.inMilliseconds / total).clamp(0.0, 1.0);
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          IconButton(tooltip: 'صف پخش', onPressed: () => _showQueue(context), icon: const Icon(Icons.queue_music)),
          Expanded(child: Text(controller.error ?? track?.title ?? 'صف پخش آماده است', maxLines: 1, overflow: TextOverflow.ellipsis)),
          IconButton(tooltip: 'قبلی', onPressed: controller.index > 0 ? controller.previous : null, icon: const Icon(Icons.skip_previous)),
          if (controller.loading) const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
          else IconButton(tooltip: controller.playing ? 'توقف' : 'پخش', onPressed: controller.toggle, icon: Icon(controller.playing ? Icons.pause_circle_filled : Icons.play_circle_fill)),
          IconButton(tooltip: 'بعدی', onPressed: controller.index + 1 < controller.tracks.length ? controller.next : null, icon: const Icon(Icons.skip_next)),
          IconButton(tooltip: 'بستن صف', onPressed: controller.clear, icon: const Icon(Icons.close, size: 20)),
        ]),
        if (total > 0) Row(children: [
          const SizedBox(width: 10), Text(_clock(controller.position), style: Theme.of(context).textTheme.labelSmall),
          Expanded(child: Slider(value: progress.toDouble(), onChanged: controller.seek)),
          Text(_clock(controller.duration), style: Theme.of(context).textTheme.labelSmall), const SizedBox(width: 10),
        ]),
      ]),
    ));
  });

  Future<void> _showQueue(BuildContext context) => showModalBottomSheet<void>(context: context, builder: (context) => SafeArea(child: ListenableBuilder(
    listenable: controller, builder: (context, _) => Column(mainAxisSize: MainAxisSize.min, children: [
      const ListTile(title: Text('صف پخش صوتی')),
      Flexible(child: ListView.builder(shrinkWrap: true, itemCount: controller.tracks.length, itemBuilder: (context, index) {
        final track = controller.tracks[index];
        return ListTile(selected: controller.index == index, leading: const Icon(Icons.audiotrack), title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis), onTap: () => controller.select(index), trailing: SaveToDeviceButton(localPath: track.localPath, url: track.localPath == null ? track.url : null, fileName: track.title, mimeType: track.mimeType ?? 'audio/mpeg'));
      })),
    ]),
  )));
}
