import '../entities/post.dart';

String normalizeNewsText(String input) => input.toLowerCase()
    .replaceAll('ي', 'ی').replaceAll('ك', 'ک').replaceAll('ى', 'ی')
    .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp(r'[\s\u200c\u200d]+'), ' ').trim();

List<Post> filterFeedPosts(List<Post> posts, {
  String query = '', List<String> mutedKeywords = const [],
  bool collapseDuplicates = false, bool urgentOnly = false,
  bool videosOnly = false, Set<String>? channelNames,
}) {
  final search = normalizeNewsText(query);
  final keywords = mutedKeywords.map(normalizeNewsText).where((s) => s.isNotEmpty).toList();
  final seen = <String, String>{};
  return posts.where((post) {
    if (channelNames != null && !channelNames.contains(post.channelUsername)) return false;
    final content = normalizeNewsText(post.content);
    final title = normalizeNewsText(post.title);
    final text = '$title $content';
    if (keywords.any(text.contains)) return false;
    if (urgentOnly && !RegExp(r'(^|[\s#])(?:فوری|خبر فوری|breaking)(?:[\s:!؛،]|$)').hasMatch(text)) return false;
    if (videosOnly && !post.attachments.any((a) => a.type == PostAttachmentType.video ||
      (a.mimeType?.startsWith('video/') ?? false) ||
      RegExp(r'\.(mp4|mkv|mov|webm)$', caseSensitive: false).hasMatch(a.fileName ?? ''))) return false;
    if (search.isNotEmpty && !normalizeNewsText('$text ${post.channelTitle} ${post.channelUsername}').contains(search)) return false;
    if (collapseDuplicates && content.length >= 60) {
      final owner = seen.putIfAbsent(content, () => post.channelUsername);
      if (owner != post.channelUsername) return false;
    }
    return true;
  }).toList(growable: false);
}
