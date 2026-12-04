import '../entities/post.dart';

/// Keep the original text for copy/share. Only collapse repeated empty lines
/// for on-screen reading, without removing paragraphs or URLs.
class NewsContent {
  const NewsContent({required this.title, required this.body});
  final String title;
  final String body;

  static String tidy(String value) => value
      .replaceAll(RegExp(r'\r\n?'), '\n')
      .replaceAll(RegExp(r'\n[ \t]*\n(?:[ \t]*\n)+'), '\n\n')
      .trim();

  factory NewsContent.fromPost(Post post) {
    final full = tidy(post.content);
    final explicit = tidy(post.title);
    if (explicit.isNotEmpty) return NewsContent(title: explicit, body: full);
    if (full.isEmpty) return const NewsContent(title: '', body: '');
    final newline = full.indexOf('\n');
    if (newline > 0 && newline <= 160) {
      return NewsContent(title: full.substring(0, newline).trim(),
        body: full.substring(newline).trim());
    }
    final sentence = full.indexOf(RegExp(r'[؟.!]'));
    if (sentence >= 18 && sentence < 160) {
      return NewsContent(title: full.substring(0, sentence + 1),
        body: full.substring(sentence + 1).trim());
    }
    if (full.length <= 160) return NewsContent(title: full, body: '');
    final split = full.lastIndexOf(' ', 160);
    // Do not split words, links, or Unicode graphemes arbitrarily.
    if (split < 30) return NewsContent(title: '', body: full);
    return NewsContent(title: full.substring(0, split),
      body: full.substring(split).trim());
  }

  static String original(Post post) => [
    if (post.title.trim().isNotEmpty) post.title.trim(),
    if (post.content.trim().isNotEmpty) post.content.trim(),
  ].join('\n\n');
}
