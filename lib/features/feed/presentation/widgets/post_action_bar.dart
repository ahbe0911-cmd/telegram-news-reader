import 'package:flutter/material.dart';

class PostActionBar extends StatelessWidget {
  const PostActionBar({required this.isBookmarked, required this.expanded,
    required this.padding, required this.onToggleExpanded, this.onBookmark,
    this.onDownload, this.onOpenSource, this.onReader, this.downloadProgress, super.key});
  final bool isBookmarked;
  final bool expanded;
  final double padding;
  final VoidCallback onToggleExpanded;
  final VoidCallback? onBookmark;
  final VoidCallback? onDownload;
  final VoidCallback? onOpenSource;
  final VoidCallback? onReader;
  final double? downloadProgress;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsetsDirectional.fromSTEB(padding - 4, 0, padding - 4, 4),
        child: Row(children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: isBookmarked ? 'حذف نشانک' : 'ذخیره خبر',
            onPressed: onBookmark,
            icon: Icon(isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              size: 22, color: isBookmarked ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          if (onDownload != null)
            IconButton(visualDensity: VisualDensity.compact,
              tooltip: 'دانلود همه رسانه‌ها', onPressed: onDownload,
              icon: Icon(Icons.download_rounded, color: Theme.of(context).colorScheme.primary)),
          if (onOpenSource != null)
            IconButton(visualDensity: VisualDensity.compact,
              tooltip: 'نمایش منبع در برنامه', onPressed: onOpenSource,
              icon: const Icon(Icons.link_rounded, size: 21)),
          const Spacer(),
          TextButton.icon(onPressed: onToggleExpanded,
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            icon: Icon(expanded ? Icons.expand_less_rounded : Icons.open_in_full_rounded, size: 20),
            label: Text(expanded ? 'بستن' : 'ادامه خبر')),
        ]),
      ),
      if (onReader != null)
        Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: onReader, icon: const Icon(Icons.auto_stories_outlined, size: 18), label: const Text('حالت مطالعه'))),
      if (downloadProgress != null)
        Padding(padding: EdgeInsetsDirectional.fromSTEB(padding, 0, padding, 7),
          child: LinearProgressIndicator(value: downloadProgress)),
    ],
  );
}
