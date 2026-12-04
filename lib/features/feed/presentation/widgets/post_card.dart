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
import '../pages/reader_view_page.dart';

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
  bool _expanded = false;

  void _toggleExpanded() {
    setState(() => _expanded = !_expanded);
    if (_expanded && !widget.isRead) widget.onRead?.call();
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
    final title = post.title.trim().isNotEmpty ? post.title.trim() : _firstLine(post.content);
    final body = post.title.trim().isNotEmpty
        ? post.content.trim()
        : post.content.trim().substring(title.length).trim();
    final images = post.attachments.where((a) => UniversalFileHandler.effectiveType(a) == PostAttachmentType.image).toList();
    final hero = images.isNotEmpty && settings.showImages ? images.first : null;
    final remaining = post.attachments.where((a) => a != hero).toList();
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
        onTap: _toggleExpanded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: unread ? 4 : 2, child: ColoredBox(color: stripe)),
            PostHeader(post: post, accent: accent, p: p,
              isRead: widget.isRead, showReadStatus: widget.showReadStatus),
            if (title.isNotEmpty)
              PostBodyText(text: title, expanded: _expanded,
                scale: settings.newsTextScale, headline: true,
                padding: EdgeInsetsDirectional.fromSTEB(p, 0, p,
                  hero == null && body.isEmpty ? 4 : 7)),
            if (hero != null)
              PostMediaContainer(attachments: [hero], hero: true,
                padding: p, localPaths: widget.localMediaPaths),
            if (body.isNotEmpty)
              PostBodyText(text: body, expanded: _expanded,
                scale: settings.newsTextScale, lineHeight: settings.newsLineHeight,
                padding: EdgeInsetsDirectional.fromSTEB(p, 7, p, 7)),
            if (remaining.isNotEmpty)
              PostMediaContainer(attachments: remaining, padding: p,
                localPaths: widget.localMediaPaths),
            PostActionBar(
              isBookmarked: widget.isBookmarked, expanded: _expanded,
              padding: p, onBookmark: widget.onBookmark,
              onDownload: widget.onDownload,
              onReader: post.content.trim().isEmpty ? null : () {
                if (!widget.isRead) widget.onRead?.call();
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ReaderViewPage(post: post)));
              },
              onToggleExpanded: _toggleExpanded,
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

  String _firstLine(String full) {
    final value = full.trim();
    // TDLib posts have no separate headline. Prefer a complete first
    // sentence/line rather than truncating the headline at 85 characters.
    final boundary = value.indexOf(RegExp(r'[؟.!\n]'));
    if (boundary >= 18 && boundary < 190) {
      return value.substring(0, boundary + 1).trim();
    }
    if (value.length <= 170) return value;
    final stop = value.lastIndexOf(' ', 170);
    return value.substring(0, stop >= 50 ? stop : 170).trim();
  }


}

