import '../../feed/domain/entities/post.dart';

enum FileKind { image, video, audio, pdf, word, sheet, presentation, text, zip, archive, binary, unknown }

abstract final class UniversalFileHandler {
  static String extension(PostAttachment attachment) {
    final name = attachment.fileName ?? Uri.tryParse(attachment.url)?.path ?? '';
    final last = name.split('/').last.toLowerCase();
    final index = last.lastIndexOf('.');
    return index < 0 ? '' : last.substring(index + 1);
  }

  static FileKind classify(PostAttachment attachment) {
    final ext = extension(attachment);
    final known = switch (ext) {
      'jpg' || 'jpeg' || 'png' || 'webp' || 'gif' || 'heic' || 'heif' || 'bmp' || 'avif' => FileKind.image,
      'mp4' || 'mkv' || 'mov' || 'webm' || 'm4v' || 'm3u8' => FileKind.video,
      'mp3' || 'ogg' || 'opus' || 'm4a' || 'wav' || 'aac' || 'flac' => FileKind.audio,
      'pdf' => FileKind.pdf,
      'docx' => FileKind.word,
      'xlsx' => FileKind.sheet,
      'pptx' => FileKind.presentation,
      'txt' || 'csv' || 'json' || 'md' || 'xml' || 'yaml' || 'yml' || 'log' => FileKind.text,
      'zip' => FileKind.zip,
      'rar' || '7z' || 'tar' || 'gz' || 'bz2' || 'xz' => FileKind.archive,
      'apk' || 'exe' || 'msi' || 'bin' || 'iso' || 'dll' || 'so' => FileKind.binary,
      _ => FileKind.unknown,
    };
    if (known != FileKind.unknown) return known;
    final mime = (attachment.mimeType ?? '').toLowerCase();
    if (mime.contains('pdf')) return FileKind.pdf;
    if (mime.contains('wordprocessingml')) return FileKind.word;
    if (mime.contains('spreadsheetml')) return FileKind.sheet;
    if (mime.contains('presentationml')) return FileKind.presentation;
    if (mime.startsWith('image/')) return FileKind.image;
    if (mime.startsWith('video/')) return FileKind.video;
    if (mime.startsWith('audio/')) return FileKind.audio;
    if (mime.startsWith('text/') || mime == 'application/json') return FileKind.text;
    return switch (attachment.type) {
      PostAttachmentType.image => FileKind.image,
      PostAttachmentType.video => FileKind.video,
      PostAttachmentType.audio => FileKind.audio,
      _ => FileKind.unknown,
    };
  }

  static PostAttachmentType effectiveType(PostAttachment attachment) => switch (classify(attachment)) {
    FileKind.image => PostAttachmentType.image,
    FileKind.video => PostAttachmentType.video,
    FileKind.audio => PostAttachmentType.audio,
    FileKind.unknown => attachment.type,
    _ => PostAttachmentType.document,
  };

  static String sizeLabel(int? bytes) {
    if (bytes == null || bytes < 0) return 'اندازه نامشخص';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
