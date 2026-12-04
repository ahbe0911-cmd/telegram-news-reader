import 'package:flutter/material.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/channel_accent.dart';
import '../../../web/presentation/pages/in_app_browser_page.dart';
import '../../../media/data/universal_file_handler.dart';
import '../../domain/entities/post.dart';
import 'post_header.dart';
import 'post_body_text.dart';
import 'post_media_container.dart';
import 'post_action_bar.dart';
import '../pages/post_details_sheet.dart';
import '../../domain/utils/news_content.dart';
import '../../../media/presentation/widgets/playback_coordinator.dart';

class PostCard extends StatefulWidget {
  const PostCard({
    required this.post,
    required this.isBookmarked,
    this.onBookmark,
    this.isRead = false,
    this.showReadStatus = true,
    this.onRead,
    this.onDownload,
    this.downloadProgress,
    this.localMediaPaths = const {},
    super.key,
  });
  final Post post;
  final bool isBookmarked;
  final bool isRead;
  final bool showReadStatus;
  final VoidCallback? onRead;
  final VoidCallback? onBookmark;
  final VoidCallback? onDownload;
  final double? downloadProgress;
  final Map<String, String> localMediaPaths;
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _opening = false;

  Future<void> _openDetails() async {
    if (_opening) return;
    _opening = true;
    if (!widget.isRead) widget.onRead?.call();
    // Pause the current media player before displaying a second media surface.
    await PlaybackCoordinator.instance.pauseActive();
    if (!mounted) return;
    try {
      await showPostDetailsSheet(context, post: widget.post,
        localPaths: widget.localMediaPaths,
        enableBookmark: widget.onBookmark != null,
        initialBookmarked: widget.isBookmarked);
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(child: AnimatedBuilder(
      animation: AppSettings.instance,
      builder: (context, _) => _buildCard(context),
    ));
  }

  Widget _buildCard(BuildContext context) {
    final settings = AppSettings.instance;
    final post = widget.post;
    final content = NewsContent.fromPost(post);
    final title = content.title;
    final body = content.body;
    final visible = post.attachments.where((a) =>
      settings.showImages || UniversalFileHandler.effectiveType(a) != PostAttachmentType.image).toList();
    final preview = visible.isEmpty ? null : visible.first;
    final hero = preview != null &&
      UniversalFileHandler.effectiveType(preview) == PostAttachmentType.image;
    final p = settings.compactCards ? 12.0 : 17.0;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = ChannelAccent.forPost(post.id, brightness: theme.brightness);
    final unread = widget.showReadStatus && !widget.isRead;
    final surface = unread
        ? Color.alphaBlend(accent.withValues(alpha: theme.brightness == Brightness.dark ? 0.10 : 0.065), colors.surfaceContainerLow)
        : colors.surfaceContainerLow;
    final stripe = unread ? accent : colors.outline;

    return Card(
      elevation: unread ? 1 : 0,
      shadowColor: accent.withValues(alpha: 0.18),
      surfaceTintColor: Colors.transparent,
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: unread ? accent.withValues(alpha: 0.28) : colors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _openDetails,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: unread ? 4 : 2, child: ColoredBox(color: stripe)),
            PostHeader(post: post, accent: accent, p: p,
              isRead: widget.isRead, showReadStatus: widget.showReadStatus),
            if (title.isNotEmpty)
              PostBodyText(text: title, expanded: false,
                scale: settings.newsTextScale, headline: true,
                padding: EdgeInsetsDirectional.fromSTEB(p, 0, p,
                  body.isEmpty ? 4 : 5)),
            if (body.isNotEmpty)
              PostBodyText(text: body, expanded: false,
                scale: settings.newsTextScale, lineHeight: settings.newsLineHeight,
                padding: EdgeInsetsDirectional.fromSTEB(p, 0, p, 6)),
            if (preview != null)
              PostMediaContainer(attachments: [preview], hero: hero,
                padding: p, localPaths: widget.localMediaPaths),
            if (visible.length > 1)
              Padding(
                padding: EdgeInsetsDirectional.only(start: p, end: p),
                child: Align(alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(onPressed: _openDetails,
                    icon: const Icon(Icons.collections_outlined, size: 17),
                    label: Text('${visible.length - 1} پیوست دیگر'))),
              ),
            PostActionBar(
              isBookmarked: widget.isBookmarked, expanded: false,
              padding: p, onBookmark: widget.onBookmark,
              onDownload: widget.onDownload,
              onToggleExpanded: _openDetails,
              onOpenSource: post.permalink == null ? null : () =>
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => InAppBrowserPage(initialUrl: post.permalink!))),
              downloadProgress: widget.downloadProgress,
            ),
          ],
        ),
      ),
    );
  }

}
