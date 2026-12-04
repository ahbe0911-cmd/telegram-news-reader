import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'news_link_text.dart';

class PostBodyText extends StatelessWidget {
  const PostBodyText({required this.text, required this.expanded,
    required this.scale, required this.padding, this.headline = false, super.key});
  final String text;
  final bool expanded;
  final double scale;
  final EdgeInsetsGeometry padding;
  final bool headline;
  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: NewsLinkText(
      text: text,
      style: headline
        ? AppTypography.newsHeadline.copyWith(
            fontFamily: AppTypography.titr, fontSize: 19 * scale,
            fontWeight: FontWeight.w700, height: 1.42)
        : AppTypography.newsBody.copyWith(fontSize: 17 * scale, height: 1.45),
      maxLines: expanded ? null : (headline ? 3 : 2),
      overflow: expanded ? TextOverflow.clip : TextOverflow.ellipsis,
    ),
  );
}
