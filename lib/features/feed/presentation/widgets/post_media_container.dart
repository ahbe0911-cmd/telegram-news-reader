import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../media/data/media_download_service.dart';
import '../../../media/data/universal_file_handler.dart';
import '../../../media/presentation/widgets/file_attachment_card.dart';
import '../../../media/presentation/widgets/open_external_file_button.dart';
import '../../../media/presentation/widgets/save_to_device_button.dart';
import '../../../media/presentation/pages/archive_preview_page.dart';
import '../../../media/presentation/widgets/audio_queue_controller.dart';
import '../../../media/presentation/pages/image_viewer_page.dart';
import '../../../media/presentation/pages/local_document_preview_page.dart';
import '../../../media/presentation/pages/office_document_viewer_page.dart';
import '../../../media/presentation/pages/pdf_viewer_page.dart';
import '../../../telegram/telegram_providers.dart';
import '../../domain/entities/post.dart';

import 'package:visibility_detector/visibility_detector.dart';
import '../../../media/presentation/widgets/inline_video_player.dart';

class PostMediaContainer extends StatelessWidget {
  const PostMediaContainer({required this.attachments, required this.localPaths,
    required this.padding, this.hero = false, super.key});
  final List<PostAttachment> attachments;
  final Map<String, String> localPaths;
  final double padding;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(padding, 4, padding, 5),
      child: LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (hero) {
          final attachment = attachments.first;
          return _MediaTile(key: ValueKey(attachment.url), attachment: attachment,
            hero: true, width: width, localPath: localPaths[attachment.url]);
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final attachment in attachments)
            Padding(padding: const EdgeInsets.only(bottom: 6),
              child: _MediaTile(key: ValueKey(attachment.url), attachment: attachment,
                width: width, localPath: localPaths[attachment.url])),
        ]);
      }),
    );
  }
}

class _MediaTile extends ConsumerStatefulWidget {
  const _MediaTile({
    required this.attachment, required this.width, this.localPath, this.hero = false, super.key,
  });
  final PostAttachment attachment;
  final double width;
  final String? localPath;
  final bool hero;
  @override
  ConsumerState<_MediaTile> createState() => _MediaTileState();
}

class _MediaTileState extends ConsumerState<_MediaTile> {
  String? _cachedPath;
  bool _busy = false;
  bool _openWhenReady = false;
  String? _error;
  bool _inlineVideo = false;
  String? _inlineLocalPath;
  bool _visibleOnce = false;
  bool _autoRequested = false;
  double? _downloadProgress;
  StreamSubscription<Map<String, dynamic>>? _fileSubscription;
  CancelToken? _cancelToken;
  bool _cancelRequested = false;

  PostAttachmentType get _type => UniversalFileHandler.effectiveType(widget.attachment);
  FileKind get _kind => UniversalFileHandler.classify(widget.attachment);

  Future<void> _cancel() async {
    if (!_busy) return;
    _cancelRequested = true;
    _openWhenReady = false;
    _cancelToken?.cancel('user cancelled');
    final id = widget.attachment.telegramFileId;
    if (id != null) {
      try { await ref.read(telegramTdlibServiceProvider).cancelDownloadFile(id); }
      catch (_) { /* completion handler keeps the UI consistent */ }
    }
  }

  @override
  void dispose() {
    unawaited(_fileSubscription?.cancel());
    super.dispose();
  }

  void _onHeroVisibility(VisibilityInfo info) {
    if (!mounted || info.visibleFraction < 0.1) return;
    if (!_visibleOnce) setState(() => _visibleOnce = true);
    if (!_autoRequested && widget.attachment.telegramFileId != null &&
        widget.localPath == null && !AppSettings.instance.dataSaver) {
      _autoRequested = true;
      _fetch(openAfter: false);
    }
  }

  Future<void> _fetch({required bool openAfter}) async {
    if (_busy) {
      if (openAfter) _openWhenReady = true;
      return;
    }
    final existing = widget.localPath ?? _cachedPath;
    if (existing != null && await File(existing).exists()) {
      if (openAfter && mounted) await _preview(existing);
      return;
    }
    if (!mounted) return;
    if (_busy) { if (openAfter) _openWhenReady = true; return; }
    setState(() { _busy = true; _error = null; _downloadProgress = null; });
    _cancelRequested = false;
    Dio? client;
    try {
      late final String path;
      final telegramId = widget.attachment.telegramFileId;
      if (telegramId != null) {
        final service = ref.read(telegramTdlibServiceProvider);
        _fileSubscription = service.fileUpdates.where((file) => file['id'] == telegramId).listen((file) {
          final local = file['local'];
          final total = (file['size'] as num?)?.toDouble() ?? 0;
          if (mounted && local is Map && total > 0) {
            final received = (local['downloaded_size'] as num?)?.toDouble() ?? 0;
            setState(() => _downloadProgress = (received / total).clamp(0, 1).toDouble());
          }
        });
        final downloaded = await service.downloadFile(telegramId);
        final local = downloaded['local'] is Map
          ? Map<String, dynamic>.from(downloaded['local'] as Map)
          : const <String, dynamic>{};
        path = local['path']?.toString() ?? '';
        if (local['is_downloading_completed'] != true || path.isEmpty || !await File(path).exists()) {
          throw const FileSystemException('دانلود از تلگرام کامل نشد.');
        }
      } else {
        client = Dio();
        _cancelToken = CancelToken();
        path = await MediaDownloadService(dio: client)
            .downloadAttachment(widget.attachment, cancelToken: _cancelToken,
              onReceiveProgress: (received, total) {
                if (mounted && total > 0) setState(() => _downloadProgress = (received / total).clamp(0, 1).toDouble());
              });
      }
      if (!mounted || _cancelRequested) return;
      setState(() => _cachedPath = path);
      if (openAfter || _openWhenReady) {
        _openWhenReady = false;
        await _preview(path);
      }
    } catch (error) {
      _openWhenReady = false;
      if (mounted && !_cancelRequested) {
        setState(() => _error = error.toString());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('دانلود انجام نشد: $error')));
      }
    } finally {
      await _fileSubscription?.cancel();
      _fileSubscription = null;
      _cancelToken = null;
      client?.close(force: true);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openAttachment() async {
    final attachment = widget.attachment;
    final existing = widget.localPath ?? _cachedPath;
    if (existing != null && await File(existing).exists()) {
      if (mounted) await _preview(existing);
      return;
    }
    if (!mounted) return;

    if (attachment.telegramFileId == null) {
      final url = Uri.tryParse(attachment.url);
      if (url != null && (url.scheme == 'http' || url.scheme == 'https')) {
        late final Widget destination;
        if (_type == PostAttachmentType.image) {
          destination = ImageViewerPage(url: attachment.url, fileName: attachment.fileName);
        } else if (_type == PostAttachmentType.video) {
          setState(() { _inlineVideo = true; _inlineLocalPath = null; });
          return;
        } else if (_type == PostAttachmentType.audio) {
          await ref.read(audioQueueProvider).playTrack(_audioTrack());
          return;
        } else if (_isPdf) {
          destination = PdfViewerPage(url: attachment.url, fileName: attachment.fileName);
        } else {
          await _fetch(openAfter: true);
          return;
        }
        if (mounted) {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => destination),
          );
        }
        return;
      }
    }
    await _fetch(openAfter: true);
  }

  AudioTrack _audioTrack([String? path]) => AudioTrack(id: widget.attachment.url, title: widget.attachment.fileName ?? 'پیام صوتی', url: widget.attachment.url, localPath: path, mimeType: widget.attachment.mimeType);

  Future<void> _queueAudio() async {
    if (_busy) return;
    final queue = ref.read(audioQueueProvider);
    if (widget.attachment.telegramFileId == null) {
      queue.enqueue(_audioTrack());
    } else {
      await _fetch(openAfter: false);
      if (!mounted) return;
      final path = widget.localPath ?? _cachedPath;
      if (path == null || !await File(path).exists()) return;
      queue.enqueue(_audioTrack(path));
    }
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('به صف پخش اضافه شد')));
  }

  bool get _isOffice => _kind == FileKind.word || _kind == FileKind.sheet;
  bool get _isPdf => _kind == FileKind.pdf;

  Future<void> _preview(String path) async {
    final attachment = widget.attachment;
    final isPdf = _isPdf;
    late final Widget destination;
    if (_type == PostAttachmentType.image) {
      destination = ImageViewerPage(url: '', localPath: path,
          fileName: attachment.fileName);
    } else if (_type == PostAttachmentType.video) {
      if (mounted) setState(() { _inlineVideo = true; _inlineLocalPath = path; });
      return;
    } else if (_type == PostAttachmentType.audio) {
      if (mounted) await ref.read(audioQueueProvider).playTrack(_audioTrack(path));
      return;
    } else if (isPdf) {
      destination = PdfViewerPage(
          url: '', localPath: path, fileName: attachment.fileName);
    } else if (_isOffice) {
      destination = OfficeDocumentViewerPage(
        path: path,
        fileName: attachment.fileName ??
            (attachment.mimeType?.contains('spreadsheet') == true
                ? 'document.xlsx' : 'document.docx'),
      );
    } else if (_kind == FileKind.zip || _kind == FileKind.presentation) {
      destination = ArchivePreviewPage(path: path, fileName: attachment.fileName,
        presentation: _kind == FileKind.presentation);
    } else {
      destination = LocalDocumentPreviewPage(
          path: path, fileName: attachment.fileName);
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => destination));
  }

  @override
  Widget build(BuildContext context) {
    final attachment = widget.attachment;

    if (widget.hero) {
      return VisibilityDetector(key: ObjectKey(this),
        onVisibilityChanged: _onHeroVisibility,
        child: LayoutBuilder(builder: (context, constraints) {
        // Full card width, with a consistent 16:9 aspect ratio.
        final width = constraints.maxWidth;
        return Center(child: SizedBox(
          width: width, height: width * 9 / 16,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Stack(fit: StackFit.expand, children: [
              if (!_visibleOnce)
                const _MediaPlaceholder()
              else if ((_cachedPath ?? widget.localPath) != null)
                Image.file(File((_cachedPath ?? widget.localPath)!),
                    cacheWidth: 768,
                    fit: BoxFit.cover,
                    errorBuilder: (_, error, stack) => const _MediaPlaceholder())
              else if (attachment.telegramFileId != null)
                const _MediaPlaceholder()
              else
                CachedNetworkImage(
                  imageUrl: attachment.url,
                  memCacheWidth: 768,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => const _MediaPlaceholder(),
                  errorWidget: (context, url, error) => const _MediaPlaceholder(),
                ),
              if (attachment.telegramFileId != null &&
                  (_cachedPath ?? widget.localPath) == null)
                Center(child: _busy
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Icon(Icons.image_outlined, color: Colors.white, size: 30)),
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _openAttachment,
                    splashColor: Colors.white24,
                    highlightColor: Colors.white10,
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
              PositionedDirectional(
                bottom: 6, end: 8,
                child: IconButton.filledTonal(
                  tooltip: 'دانلود یا نمایش تصویر',
                  onPressed: _openAttachment,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.90),
                    foregroundColor: AppPalette.primary,
                  ),
                  icon: Icon((_cachedPath ?? widget.localPath) == null
                    ? Icons.download_rounded : Icons.open_in_full_rounded, size: 21),
                ),
              ),
              if (_error != null)
                PositionedDirectional(
                  bottom: 10, start: 8,
                  child: Icon(Icons.error_outline_rounded, color: Colors.white)),
            ]),
          ),
        ));
      }));
    }
    if (_type == PostAttachmentType.video) {
      if (_inlineVideo) {
        return SizedBox(width: widget.width, child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineVideoPlayer(key: ValueKey(_inlineLocalPath ?? attachment.url),
              url: attachment.url, localPath: _inlineLocalPath,
              thumbnailUrl: attachment.thumbnailUrl, autoPlay: true),
            if (_inlineLocalPath != null)
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                SaveToDeviceButton(localPath: _inlineLocalPath, fileName: attachment.fileName, mimeType: attachment.mimeType),
                OpenExternalFileButton(path: _inlineLocalPath!, fileName: attachment.fileName),
              ]),
            Align(alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(onPressed: () => setState(() {
                _inlineVideo = false;
              }), icon: const Icon(Icons.close), label: const Text('بستن پخش'))),
          ],
        ));
      }
      return SizedBox(
        width: widget.width,
        child: Material(
          color: AppPalette.ink,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _openAttachment,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (attachment.thumbnailUrl != null)
                    CachedNetworkImage(
                      imageUrl: attachment.thumbnailUrl!,
                      memCacheWidth: 768,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => const SizedBox.shrink(),
                    )
                  else
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppPalette.ink, AppPalette.primary],
                        ),
                      ),
                    ),
                  Center(
                    child: _busy
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Icon(
                            Icons.play_circle_fill_rounded,
                            size: 55,
                            color: Colors.white,
                          ),
                  ),
                  PositionedDirectional(
                    start: 12,
                    bottom: 10,
                    child: Text(
                      'پخش ویدئو',
                      style: AppTypography.ui.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    end: 6,
                    bottom: 3,
                    child: IconButton(
                      tooltip: 'دانلود ویدئو',
                      onPressed: _busy ? null : () => _fetch(openAfter: false),
                      icon: const Icon(Icons.download_rounded, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_type == PostAttachmentType.audio) {
      return SizedBox(
        width: widget.width,
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _openAttachment,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              child: Row(
                children: [
                  _busy
                      ? const SizedBox(
                          width: 37,
                          height: 37,
                          child: Padding(
                            padding: EdgeInsets.all(6),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : const Icon(
                          Icons.play_circle_fill_rounded,
                          color: AppPalette.primary,
                          size: 37,
                        ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          attachment.fileName ?? 'پیام صوتی',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            for (final size in <double>[8, 14, 11, 20, 13, 17, 9, 14])
                              Container(
                                width: 3,
                                height: size,
                                margin: const EdgeInsets.only(left: 3),
                                decoration: BoxDecoration(
                                  color: AppPalette.primary.withValues(alpha: 0.52),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            const SizedBox(width: 7),
                            Text(
                              'پخش',
                              style: AppTypography.secondary.copyWith(fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(tooltip: 'افزودن به صف پخش', onPressed: _busy ? null : _queueAudio, icon: const Icon(Icons.playlist_add, size: 20)),
                  IconButton(
                    tooltip: 'دانلود فایل صوتی',
                    onPressed: _busy ? null : () => _fetch(openAfter: false),
                    icon: const Icon(
                      Icons.download_rounded,
                      color: AppPalette.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return FileAttachmentCard(
      attachment: attachment,
      localPath: _cachedPath ?? widget.localPath,
      busy: _busy, progress: _downloadProgress,
      onOpen: _openAttachment,
      onDownload: () => _fetch(openAfter: false),
      onCancel: _cancel,
    );
  }
}

class _MediaPlaceholder extends StatelessWidget {
  const _MediaPlaceholder();
  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor: const Color(0xFFA5B6E7),
    highlightColor: const Color(0xFFE7E8FB),
    child: const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFB6C6FA), Color(0xFFCCB8EF), Color(0xFFFFD5C5)])),
      child: Center(child: Icon(Icons.newspaper_rounded,
        color: Colors.white, size: 34)),
    ),
  );
}
