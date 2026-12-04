import 'package:flutter/material.dart';
import '../../../feed/domain/entities/post.dart';
import '../../data/universal_file_handler.dart';
import 'open_external_file_button.dart';
import 'save_to_device_button.dart';

class FileAttachmentCard extends StatelessWidget {
  const FileAttachmentCard({required this.attachment, required this.busy,
    required this.onOpen, required this.onDownload, required this.onCancel,
    this.localPath, this.progress, super.key});
  final PostAttachment attachment;
  final bool busy;
  final String? localPath;
  final double? progress;
  final VoidCallback onOpen;
  final VoidCallback onDownload;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final kind = UniversalFileHandler.classify(attachment);
    final ext = UniversalFileHandler.extension(attachment).toUpperCase();
    final icon = switch (kind) {
      FileKind.pdf => Icons.picture_as_pdf_outlined,
      FileKind.sheet => Icons.table_chart_outlined,
      FileKind.presentation => Icons.slideshow_rounded,
      FileKind.zip || FileKind.archive => Icons.folder_zip_outlined,
      FileKind.binary => Icons.insert_drive_file_outlined,
      FileKind.image => Icons.image_outlined,
      _ => Icons.description_outlined,
    };
    return SizedBox(width: 290, child: Card(
      color: colors.surfaceContainerHighest,
      child: Padding(padding: const EdgeInsets.all(10), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(icon, size: 31, color: colors.primary),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(attachment.fileName ?? 'فایل', maxLines: 2, overflow: TextOverflow.ellipsis),
              Text('${ext.isEmpty ? 'FILE' : ext} · ${UniversalFileHandler.sizeLabel(attachment.sizeBytes)}',
                style: Theme.of(context).textTheme.bodySmall),
            ])),
            if (busy) SizedBox(width: 24, height: 24, child: CircularProgressIndicator(value: progress, strokeWidth: 3)),
          ]),
          if (busy)
            TextButton.icon(onPressed: onCancel, icon: const Icon(Icons.close), label: const Text('لغو دانلود'))
          else
            Wrap(alignment: WrapAlignment.end, children: [
              TextButton(onPressed: onOpen, child: const Text('نمایش')),
              if (localPath == null) IconButton(onPressed: onDownload,
                tooltip: 'دانلود یا تلاش دوباره', icon: const Icon(Icons.download_rounded))
              else ...[
                SaveToDeviceButton(localPath: localPath, fileName: attachment.fileName, mimeType: attachment.mimeType),
                OpenExternalFileButton(path: localPath!, fileName: attachment.fileName),
              ],
            ]),
        ],
      )),
    ));
  }
}
