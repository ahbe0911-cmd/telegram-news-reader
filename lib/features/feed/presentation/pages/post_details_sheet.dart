import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/channel_accent.dart';
import '../../../media/data/device_save_service.dart';
import '../../../media/data/universal_file_handler.dart';
import '../../../telegram/telegram_providers.dart';
import '../../../web/presentation/pages/in_app_browser_page.dart';
import '../../domain/entities/post.dart';
import '../../domain/utils/news_content.dart';
import '../widgets/post_header.dart';
import '../widgets/post_body_text.dart';
import '../widgets/post_media_container.dart';
import 'reader_view_page.dart';

Future<void> showPostDetailsSheet(BuildContext context, {
  required Post post, required Map<String, String> localPaths,
  bool enableBookmark = false, bool initialBookmarked = false,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  barrierColor: Colors.black.withValues(alpha: 0.38),
  sheetAnimationStyle: const AnimationStyle(
    duration: Duration(milliseconds: 280),
    reverseDuration: Duration(milliseconds: 220)),
  builder: (context) => PostDetailsSheet(post: post, localPaths: localPaths,
    enableBookmark: enableBookmark, initialBookmarked: initialBookmarked),
);

class PostDetailsSheet extends StatelessWidget {
  const PostDetailsSheet({required this.post, required this.localPaths,
    this.enableBookmark = false, this.initialBookmarked = false, super.key});
  final Post post;
  final Map<String, String> localPaths;
  final bool enableBookmark;
  final bool initialBookmarked;

  String get _text => NewsContent.original(post);

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _text));
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('متن خبر کپی شد')));
  }

  Future<void> _share(BuildContext context) async {
    try {
      await SharePlus.instance.share(ShareParams(text: [
        _text, if (post.permalink != null) post.permalink!,
      ].where((s) => s.isNotEmpty).join('\n\n')));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اشتراک‌گذاری انجام نشد')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = ChannelAccent.forPost(post.id, brightness: Theme.of(context).brightness);
    final content = NewsContent.fromPost(post);
    final settings = AppSettings.instance;
    return DraggableScrollableSheet(
      initialChildSize: 0.90, minChildSize: 0.35, maxChildSize: 1,
      expand: false, snap: true, snapSizes: const [0.90],
      builder: (context, controller) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: Material(
            color: colors.surface,
            child: Column(children: [
              Container(width: 38, height: 4,
                margin: const EdgeInsets.only(top: 9, bottom: 3),
                decoration: BoxDecoration(color: colors.outline,
                  borderRadius: BorderRadius.circular(10))),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  Expanded(child: Text('متن کامل خبر',
                    style: Theme.of(context).textTheme.titleMedium)),
                  IconButton(tooltip: 'حالت مطالعه',
                    icon: const Icon(Icons.auto_stories_outlined),
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => ReaderViewPage(post: post)))),
                  IconButton(tooltip: 'بستن متن کامل',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded)),
                ])),
              const Divider(height: 1),
              Expanded(child: ListenableBuilder(listenable: settings,
                builder: (context, _) => ListView(
                  controller: controller, padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    PostHeader(post: post, accent: accent, p: 16, showReadStatus: false),
                    if (content.title.isNotEmpty)
                      PostBodyText(key: const ValueKey('details-title'),
                        text: content.title, expanded: true, headline: true,
                        scale: settings.newsTextScale,
                        padding: const EdgeInsets.fromLTRB(16, 5, 16, 10)),
                    if (content.body.isNotEmpty)
                      PostBodyText(key: const ValueKey('details-body'),
                        text: content.body, expanded: true, scale: settings.newsTextScale,
                        lineHeight: settings.newsLineHeight,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12)),
                    for (final attachment in post.attachments)
                      PostMediaContainer(attachments: [attachment],
                        localPaths: localPaths, padding: 16,
                        hero: UniversalFileHandler.effectiveType(attachment) == PostAttachmentType.image),
                  ],
                ))),
              const Divider(height: 1),
              SafeArea(top: false, child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  if (enableBookmark) _SheetBookmark(post: post, initialBookmarked: initialBookmarked),
                  if (post.attachments.isNotEmpty) _SheetDownload(post: post, localPaths: localPaths),
                  IconButton(tooltip: 'کپی متن', onPressed: () => _copy(context),
                    icon: const Icon(Icons.copy_rounded)),
                  IconButton(tooltip: 'اشتراک‌گذاری', onPressed: () => _share(context),
                    icon: const Icon(Icons.share_outlined)),
                  if (post.permalink != null)
                    IconButton(tooltip: 'منبع خبر', icon: const Icon(Icons.link_rounded),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => InAppBrowserPage(initialUrl: post.permalink!)))),
                ]),
              )),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SheetBookmark extends ConsumerStatefulWidget {
  const _SheetBookmark({required this.post, required this.initialBookmarked});
  final Post post;
  final bool initialBookmarked;
  @override
  ConsumerState<_SheetBookmark> createState() => _SheetBookmarkState();
}
class _SheetBookmarkState extends ConsumerState<_SheetBookmark> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(savedBookmarksProvider).asData?.value
      .any((entry) => entry.post.id == widget.post.id) ?? widget.initialBookmarked;
    return IconButton(tooltip: saved ? 'حذف نشانک' : 'ذخیره خبر',
      icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
      onPressed: _busy ? null : () async {
        setState(() => _busy = true);
        try {
          final repo = await ref.read(bookmarkRepositoryProvider.future);
          if (saved) {
            await repo.remove(widget.post.id);
          } else {
            await repo.save(widget.post);
          }
        } catch (_) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ذخیره خبر انجام نشد')));
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      });
  }
}

class _SheetDownload extends ConsumerStatefulWidget {
  const _SheetDownload({required this.post, required this.localPaths});
  final Post post;
  final Map<String, String> localPaths;
  @override
  ConsumerState<_SheetDownload> createState() => _SheetDownloadState();
}
class _SheetDownloadState extends ConsumerState<_SheetDownload> {
  bool _busy = false;
  Future<void> _download() async {
    if (_busy) return;
    final confirm = await showDialog<bool>(context: context, builder: (context) =>
      AlertDialog(title: const Text('دانلود پیوست‌ها'),
        content: Text('همه ${widget.post.attachments.length} پیوست در حافظه گوشی ذخیره شوند؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لغو')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('دانلود')),
        ]));
    if (confirm != true || !mounted || _busy) return;
    setState(() => _busy = true);
    var completed = 0;
    try {
      final service = ref.read(telegramTdlibServiceProvider);
      for (final attachment in widget.post.attachments) {
        if (!mounted) break;
        try {
          var local = widget.localPaths[attachment.url];
          if (local != null && !await File(local).exists()) local = null;
          if (local == null && attachment.telegramFileId != null) {
            final result = await service.downloadFile(attachment.telegramFileId!);
            final data = result['local'];
            if (data is! Map || data['is_downloading_completed'] != true) continue;
            local = data['path']?.toString();
            if (local == null || local.isEmpty) continue;
          }
          await DeviceSaveService.save(localPath: local,
            url: local == null ? attachment.url : null,
            fileName: attachment.fileName, mimeType: attachment.mimeType);
          completed++;
        } catch (_) { /* Continue with remaining attachments. */ }
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$completed از ${widget.post.attachments.length} پیوست ذخیره شد')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'دانلود همه پیوست‌ها', onPressed: _busy ? null : _download,
    icon: _busy ? const SizedBox(width: 20, height: 20,
      child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download_rounded));
}
