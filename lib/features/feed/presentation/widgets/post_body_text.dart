import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'news_link_text.dart';

class PostBodyText extends StatelessWidget {
  const PostBodyText({required this.text, required this.expanded,
    required this.scale, required this.padding, this.headline = false,
    this.lineHeight = 1.55, super.key});
  final String text;
  final bool expanded;
  final double scale;
  final EdgeInsetsGeometry padding;
  final bool headline;
  final double lineHeight;
  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: NewsLinkText(
      text: text,
      textAlign: headline ? TextAlign.start : TextAlign.justify,
      style: headline
        ? AppTypography.newsHeadline.copyWith(
            fontFamily: AppTypography.titr, fontSize: (expanded ? 20 : 18) * scale,
            fontWeight: FontWeight.w700, height: 1.4)
        : AppTypography.newsBody.copyWith(fontSize: (expanded ? 16 : 15) * scale, height: lineHeight),
      maxLines: expanded ? null : (headline ? 2 : 3),
      overflow: expanded ? TextOverflow.clip : TextOverflow.ellipsis,
    ),
  );
}
