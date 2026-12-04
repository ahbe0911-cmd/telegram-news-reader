import 'package:flutter/material.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../telegram/presentation/proxy_settings_page.dart';
import '../../../feed/presentation/pages/topic_folders_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: AnimatedBuilder(
        animation: settings,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
          children: [
            Text('نمایش و مطالعه', style: AppTypography.ui.copyWith(
              fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary,
            )),
            const SizedBox(height: 10),
            Card(child: Column(children: [
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('پوسته برنامه'),
                subtitle: Wrap(spacing: 8, children: [
                  for (final item in ReaderAppearance.values)
                    ChoiceChip(label: Text(switch (item) {
                      ReaderAppearance.light => 'روشن',
                      ReaderAppearance.dark => 'تاریک',
                      ReaderAppearance.amoled => 'AMOLED',
                    }), selected: settings.appearance == item,
                    onSelected: (selected) { if (selected) settings.setAppearance(item); }),
                ]),
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                secondary: const Icon(Icons.view_agenda_outlined, color: AppPalette.primary),
                title: const Text('کارت‌های جمع‌وجور'),
                subtitle: const Text('فاصله کمتر بین خبرها'),
                value: settings.compactCards,
                onChanged: settings.setCompact,
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                secondary: const Icon(Icons.photo_outlined, color: AppPalette.primary),
                title: const Text('نمایش تصاویر خبر'),
                value: settings.showImages, onChanged: settings.setImages,
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                secondary: const Icon(Icons.data_saver_on_outlined, color: AppPalette.primary),
                title: const Text('صرفه‌جویی در مصرف اینترنت'),
                subtitle: const Text('دانلود خودکار تصویرهای تلگرام غیرفعال شود'),
                value: settings.dataSaver, onChanged: settings.setDataSaver,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.text_fields_rounded, color: AppPalette.primary),
                title: const Text('اندازه متن خبر'),
                subtitle: Slider(
                  value: settings.newsTextScale,
                  min: 0.85, max: 1.35, divisions: 10,
                  onChanged: (value) { settings.setTextScale(value); },
                ),
                trailing: Text('${(settings.newsTextScale * 100).round()}٪'),
              ),
              const Divider(height: 1),
              ListTile(title: const Text('فاصله خطوط'),
                subtitle: Slider(value: settings.newsLineHeight, min: 1.35, max: 2.1,
                  divisions: 15, onChanged: settings.setLineHeight),
                trailing: Text(settings.newsLineHeight.toStringAsFixed(2))),
              const Divider(height: 1),
              ListTile(title: const Text('سقف حافظه تصاویر (MB)'),
                subtitle: Slider(value: settings.imageCacheMb.toDouble(), min: 32, max: 128,
                  divisions: 6, onChanged: (value) => settings.setImageCacheMb(value.round())),
                trailing: Text('${settings.imageCacheMb}')),
            ])),
            const SizedBox(height: 18),
            Text('فیلتر خبرها', style: AppTypography.ui.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)),
            const SizedBox(height: 10),
            Card(child: Column(children: [
              ListTile(leading: const Icon(Icons.folder_outlined),
                title: const Text('پوشه‌های موضوعی'),
                subtitle: const Text('مدیریت دسته‌بندی‌های جست‌وجو'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const TopicFoldersPage()))),
              const Divider(height: 1),
              SwitchListTile.adaptive(title: const Text('جمع‌کردن خبرهای تکراری'), subtitle: const Text('فقط متن بلند یکسان از کانال‌های مختلف'), value: settings.collapseDuplicates, onChanged: settings.setCollapseDuplicates),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.filter_alt_outlined), title: const Text('کلمات و هشتگ‌های بی‌صدا'), subtitle: Text(settings.mutedKeywords.isEmpty ? 'هیچ فیلتری تنظیم نشده' : settings.mutedKeywords.join('، ')), onTap: () async {
                final result = await showDialog<String>(context: context, builder: (_) => _KeywordDialog(initial: settings.mutedKeywords.join('\n')));
                if (result != null) await settings.setMutedKeywords(result.split(RegExp(r'[,،\n]')));
              }),
            ])),
            const SizedBox(height: 18),
            Text('اتصال و شبکه', style: AppTypography.ui.copyWith(
              fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary,
            )),
            const SizedBox(height: 10),
            Card(child: ListTile(leading: const Icon(Icons.shield_outlined), title: const Text('پروکسی تلگرام'), subtitle: const Text('اتصال مستقیم، MTProto و SOCKS5'), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProxySettingsPage())))),
            Card(child: SwitchListTile.adaptive(
              secondary: const Icon(Icons.rss_feed_rounded),
              title: const Text('مسیر جایگزین RSS'),
              subtitle: const Text('در اتصال کند، فقط نام کاربری کانال‌های عمومی به RSSHub ارسال شود. برای کانال خصوصی استفاده نمی‌شود.'),
              value: settings.rssFallbackEnabled,
              onChanged: settings.setRssFallback,
            )),
            const SizedBox(height: 18),
            Text('برنامه', style: AppTypography.ui.copyWith(
              fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary,
            )),
            const SizedBox(height: 10),
            Card(child: Column(children: [
              const ListTile(
                leading: Icon(Icons.info_outline_rounded),
                title: Text('TelePulse'),
                subtitle: Text('نسخه ۲.۱.۱؛ اتصال مستقیم به تلگرام'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded),
                title: const Text('بازنشانی تنظیمات نمایش'),
                subtitle: const Text('حساب تلگرام و کانال‌ها بدون تغییر می‌مانند'),
                onTap: () async {
                  await settings.reset();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تنظیمات نمایش بازنشانی شد.')),
                    );
                  }
                },
              ),
            ])),
          ],
        ),
      ),
    );
  }
}

class _KeywordDialog extends StatefulWidget {
  const _KeywordDialog({required this.initial});
  final String initial;
  @override
  State<_KeywordDialog> createState() => _KeywordDialogState();
}
class _KeywordDialogState extends State<_KeywordDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(title: const Text('فیلتر کلمات'), content: TextField(controller: _controller, maxLines: 5, decoration: const InputDecoration(hintText: '#تبلیغات، تخفیف', helperText: 'هر عبارت را با ویرگول یا خط جدید جدا کن.')), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('لغو')), FilledButton(onPressed: () => Navigator.pop(context, _controller.text), child: const Text('ذخیره'))]);
}
