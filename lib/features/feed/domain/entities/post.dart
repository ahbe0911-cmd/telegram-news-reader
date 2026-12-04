enum PostAttachmentType {
  image,
  video,
  audio,
  document,
  unknown,
}

final class PostAttachment {
  const PostAttachment({
    required this.url,
    required this.type,
    this.mimeType,
    this.fileName,
    this.thumbnailUrl,
    this.telegramFileId,
    this.sizeBytes,
  });

  final String url;
  final PostAttachmentType type;
  final String? mimeType;
  final String? fileName;
  final String? thumbnailUrl;

  /// Native TDLib file identifier; null for ordinary HTTP attachments.
  final int? telegramFileId;
  /// Exact source size, when provided; unknown sizes remain null.
  final int? sizeBytes;
}

final class Post {
  Post({
    required this.id,
    required this.channelUsername,
    required this.channelTitle,
    required this.title,
    required this.content,
    required this.sourceUrl,
    this.publishedAt,
    this.updatedAt,
    this.permalink,
    List<PostAttachment> attachments = const [],
  }) : attachments = List.unmodifiable(attachments);

  final String id;
  final String channelUsername;
  final String channelTitle;
  final String title;
  final String content;
  final String sourceUrl;
  final DateTime? publishedAt;
  /// Telegram edit timestamp, if the original message was modified.
  final DateTime? updatedAt;
  /// Most recently changed timestamp for unified chronological ordering.
  DateTime? get sortTimestamp =>
      updatedAt != null &&
              (publishedAt == null || updatedAt!.isAfter(publishedAt!))
          ? updatedAt
          : publishedAt;
  final String? permalink;
  final List<PostAttachment> attachments;

  bool get hasMedia => attachments.isNotEmpty;
}
