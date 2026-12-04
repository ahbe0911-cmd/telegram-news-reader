import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../feed/domain/entities/post.dart';

final class MediaDownloadService {
  const MediaDownloadService({required this.dio});

  final Dio dio;

  Future<String> downloadAttachment(
    PostAttachment attachment, {
    void Function(int received, int total)? onReceiveProgress,
    CancelToken? cancelToken,
  }) async {
    final uri = Uri.tryParse(attachment.url);
    if (uri == null || !['https', 'http'].contains(uri.scheme) || uri.host.isEmpty) {
      throw const FormatException('نشانی دانلود معتبر نیست.');
    }
    final appDirectory = await getApplicationDocumentsDirectory();
    final mediaDirectory = Directory('${appDirectory.path}/offline_media');
    await mediaDirectory.create(recursive: true);

    final fileName = _safeFileName(attachment);
    final target = File(
      '${mediaDirectory.path}/${_stableHash(attachment.url)}_$fileName',
    );

    if (await target.exists()) {
      final length = await target.length();
      if (length > 0 && (attachment.sizeBytes == null || length == attachment.sizeBytes)) {
        return target.path;
      }
    }
    final temp = await mediaDirectory.createTemp('download_');
    final partial = File('${temp.path}/partial');
    try {
      await dio.download(attachment.url, partial.path,
        onReceiveProgress: onReceiveProgress, cancelToken: cancelToken,
        deleteOnError: true);
      if (!await partial.exists() || await partial.length() == 0) {
        throw const FileSystemException('فایل دانلودشده معتبر نیست.');
      }
      if (attachment.sizeBytes != null && await partial.length() != attachment.sizeBytes) {
        throw const FileSystemException('اندازه فایل با منبع تطابق ندارد.');
      }
      await partial.rename(target.path);
      return target.path;
    } finally {
      await temp.delete(recursive: true);
    }
  }

  String _safeFileName(PostAttachment attachment) {
    final original = attachment.fileName?.trim();
    var candidate = original == null || original.isEmpty ? 'media' : original;
    try { candidate = Uri.decodeComponent(candidate); } on FormatException { /* literal name */ }
    final safe = candidate.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (safe.isEmpty) return 'media';
    return safe.length > 150 ? safe.substring(safe.length - 150) : safe;
  }

  String _stableHash(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16);
  }
}
