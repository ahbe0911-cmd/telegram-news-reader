import 'package:flutter/material.dart';
import '../../../../core/formatters/persian_news_date.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/post.dart';

class PostHeader extends StatelessWidget {
  const PostHeader({required this.post, required this.accent,
    required this.p, this.isRead = false, this.showReadStatus = true, super.key});
  final Post post;
  final Color accent;
  final double p;
  final bool isRead;
  final bool showReadStatus;
  @override
  Widget build(BuildContext context) => Padding(
              padding: EdgeInsets.fromLTRB(p, p - 2, p, 8),
              child: Row(children: [
                Container(
                  width: 34, height: 34,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.newspaper_rounded, color: accent.computeLuminance() > 0.45 ? Colors.black : Colors.white, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.channelTitle, maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui.copyWith(
                        fontWeight: FontWeight.w800, fontSize: 13,
                        color: accent)),
                    Text(post.channelUsername.startsWith('chat_')
                        ? 'کانال خصوصی' : '@${post.channelUsername}',
                      textDirection: post.channelUsername.startsWith('chat_')
                        ? TextDirection.rtl : TextDirection.ltr,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: AppTypography.secondary.copyWith(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ])),
                const SizedBox(width: 7),
                if (post.sortTimestamp != null || showReadStatus)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (showReadStatus)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isRead
                              ? Theme.of(context).colorScheme.surfaceContainerHighest
                              : accent.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(isRead ? Icons.done_all_rounded : Icons.fiber_manual_record,
                              size: 10, color: isRead
                                ? Theme.of(context).colorScheme.onSurfaceVariant : accent),
                            const SizedBox(width: 3),
                            Text(isRead ? 'خوانده شده' : 'جدید',
                              style: AppTypography.ui.copyWith(fontSize: 10,
                                fontWeight: FontWeight.w800, color: isRead
                                  ? Theme.of(context).colorScheme.onSurfaceVariant : accent)),
                          ]),
                        ),
                      if (post.sortTimestamp != null) ...[
                      Text(
                        PersianNewsDate.relative(post.sortTimestamp!),
                        textAlign: TextAlign.left,
                        textDirection: TextDirection.rtl,
                        style: AppTypography.secondary.copyWith(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        PersianNewsDate.exact(post.sortTimestamp!),
                        textAlign: TextAlign.left,
                        textDirection: TextDirection.ltr,
                        style: AppTypography.secondary.copyWith(
                          fontFamily: AppTypography.nazanin,
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      ],
                    ],
                  ),
              ]),
            );
}
