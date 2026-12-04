import 'package:flutter/material.dart';
import '../../../../core/settings/app_settings.dart';
import '../../domain/entities/post.dart';
import '../widgets/news_link_text.dart';
import '../../domain/utils/news_content.dart';

class ReaderViewPage extends StatelessWidget {
  const ReaderViewPage({required this.post, super.key});
  final Post post;
  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    final content = NewsContent.fromPost(post);
    return Scaffold(appBar: AppBar(title: const Text('حالت مطالعه'), actions: [
      IconButton(tooltip: 'کوچک‌تر کردن متن', onPressed: () => settings.setTextScale(settings.newsTextScale - .05), icon: const Icon(Icons.text_decrease)),
      IconButton(tooltip: 'بزرگ‌تر کردن متن', onPressed: () => settings.setTextScale(settings.newsTextScale + .05), icon: const Icon(Icons.text_increase)),
    ]), body: ListenableBuilder(listenable: settings, builder: (context, _) => SelectionArea(child: ListView(
      padding: const EdgeInsets.all(24), children: [
        Text(post.channelTitle, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 20),
        if (content.title.isNotEmpty) Text(content.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        NewsLinkText(text: content.body, textAlign: TextAlign.justify, style: TextStyle(fontSize: 16 * settings.newsTextScale, height: settings.newsLineHeight, color: Theme.of(context).colorScheme.onSurface)),
      ],
    ))));
  }
}
