import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

class OpenExternalFileButton extends StatelessWidget {
  const OpenExternalFileButton({required this.path, this.fileName, this.foregroundColor, super.key});
  final String path;
  final String? fileName;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    if ((fileName ?? path).toLowerCase().endsWith('.apk')) return const SizedBox.shrink();
    return IconButton(tooltip: 'بازکردن با برنامه دیگر',
      icon: Icon(Icons.open_in_new_rounded, color: foregroundColor),
      onPressed: () async {
        try {
          final result = await OpenFilex.open(path);
          if (!context.mounted || result.type == ResultType.done) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('برنامه مناسبی برای بازکردن فایل پیدا نشد.')));
        } catch (_) {
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('بازکردن فایل با برنامه خارجی ناموفق بود.')));
        }
      });
  }
}
