import 'package:flutter/material.dart';
import '../../../../core/formatters/persian_news_date.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/post.dart';

class PostHeader extends StatelessWidget {
  const PostHeader({required this.post, required this.accent,
    required this.p, super.key});
  final Post post;
  final Color accent;
  final double p;
  @override
  Widget build(BuildContext context) => Padding(
              padding: EdgeInsets.fromLTRB(p, p, p, 8),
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
                if (post.sortTimestamp != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                  ),
              ]),
            );
}
