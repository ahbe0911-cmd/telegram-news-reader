import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../channels/domain/entities/telegram_channel.dart';

class TopicFoldersPage extends ConsumerWidget {
  const TopicFoldersPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channels = ref.watch(telegramChannelsProvider);
    final settings = AppSettings.instance;
    return Scaffold(appBar: AppBar(title: const Text('پوشه‌های موضوعی')), body: channels.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(child: Text('دریافت کانال‌ها ناموفق بود')),
      data: (items) => ListenableBuilder(listenable: settings, builder: (context, _) => ListView(
        padding: const EdgeInsets.all(14), children: [
          for (final entry in settings.topicFolders.entries) Card(child: ListTile(
            leading: const Icon(Icons.folder_outlined), title: Text(entry.key), subtitle: Text('${entry.value.length} کانال'),
            onTap: () => _edit(context, items, entry.key),
            trailing: IconButton(tooltip: 'حذف پوشه', icon: const Icon(Icons.delete_outline), onPressed: () async {
              final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('حذف پوشه؟'), content: const Text('کانال‌ها حذف نمی‌شوند.'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف'))]));
              if (confirmed == true) await settings.deleteTopicFolder(entry.key);
            }),
          )),
          FilledButton.icon(onPressed: () => _edit(context, items, null), icon: const Icon(Icons.add), label: const Text('پوشه جدید')),
        ],
      )),
    ));
  }
  Future<void> _edit(BuildContext context, List<TelegramChannel> channels, String? name) =>
    showDialog<void>(context: context, builder: (_) => _FolderEditor(channels: channels, previous: name));
}

class _FolderEditor extends StatefulWidget {
  const _FolderEditor({required this.channels, this.previous});
  final List<TelegramChannel> channels;
  final String? previous;
  @override
  State<_FolderEditor> createState() => _FolderEditorState();
}
class _FolderEditorState extends State<_FolderEditor> {
  late final _name = TextEditingController(text: widget.previous ?? '');
  late final _selected = (AppSettings.instance.topicFolders[widget.previous] ?? []).toSet();
  String? _error;
  @override
  void dispose() { _name.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(title: const Text('پوشه موضوعی'), content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
    TextField(controller: _name, maxLength: 40, decoration: InputDecoration(labelText: 'نام پوشه', errorText: _error)),
    Flexible(child: ListView(shrinkWrap: true, children: [
      for (final channel in widget.channels) CheckboxListTile(value: _selected.contains(channel.username), title: Text(channel.title), onChanged: (value) => setState(() { if (value == true) { _selected.add(channel.username); } else { _selected.remove(channel.username); } })),
    ])),
  ])), actions: [
    TextButton(onPressed: () => Navigator.pop(context), child: const Text('لغو')),
    FilledButton(onPressed: () async {
      final name = _name.text.trim();
      if (name.isEmpty || (name != widget.previous && AppSettings.instance.topicFolders.containsKey(name))) {
        setState(() => _error = 'نام معتبر و غیرتکراری وارد کن.'); return;
      }
      await AppSettings.instance.saveTopicFolder(name, _selected.toList(), previous: widget.previous);
      if (context.mounted) Navigator.pop(context);
    }, child: const Text('ذخیره')),
  ]);
}
