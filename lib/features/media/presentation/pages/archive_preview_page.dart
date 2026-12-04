import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../data/safe_zip_preview.dart';
import '../../data/universal_file_handler.dart';
import '../widgets/save_to_device_button.dart';
import '../widgets/open_external_file_button.dart';

class ArchivePreviewPage extends StatefulWidget {
  const ArchivePreviewPage({required this.path, this.fileName, this.presentation = false, super.key});
  final String path;
  final String? fileName;
  final bool presentation;
  @override
  State<ArchivePreviewPage> createState() => _ArchivePreviewPageState();
}

class _ArchivePreviewPageState extends State<ArchivePreviewPage> {
  late final Future<Object> _data;
  @override
  void initState() {
    super.initState();
    _data = widget.presentation ? compute(decodePptxForPreview, widget.path)
      : compute(listZipForPreview, widget.path);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.fileName ?? 'پیش‌نمایش فایل'), actions: [
      OpenExternalFileButton(path: widget.path, fileName: widget.fileName),
      SaveToDeviceButton(localPath: widget.path, fileName: widget.fileName),
    ]),
    body: FutureBuilder<Object>(future: _data, builder: (context, snapshot) {
      if (snapshot.hasError) return const Center(child: Text('پیش‌نمایش داخلی ممکن نیست؛ فایل را با برنامه دیگر باز کنید.'));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      if (widget.presentation) {
        final slides = snapshot.data! as List<String>;
        return ListView.builder(itemCount: slides.length, padding: const EdgeInsets.all(12),
          itemBuilder: (context, index) => Card(child: Padding(padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('اسلاید ${index + 1}', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8), SelectableText(slides[index]),
            ]))));
      }
      final entries = snapshot.data! as List<ZipPreviewEntry>;
      return ListView.builder(itemCount: entries.length, itemBuilder: (context, index) {
        final entry = entries[index];
        return ListTile(leading: const Icon(Icons.insert_drive_file_outlined),
          title: Text(entry.name, textDirection: TextDirection.ltr),
          subtitle: Text(UniversalFileHandler.sizeLabel(entry.size)));
      });
    }),
  );
}
