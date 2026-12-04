import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../telegram_providers.dart';

class ProxySettingsPage extends ConsumerStatefulWidget {
  const ProxySettingsPage({super.key});
  @override
  ConsumerState<ProxySettingsPage> createState() => _ProxySettingsPageState();
}

class _ProxySettingsPageState extends ConsumerState<ProxySettingsPage> {
  List<Map<String, dynamic>> _proxies = [];
  bool _busy = false;
  String? _error;
  @override
  void initState() { super.initState(); Future.microtask(_load); }

  Future<void> _load() => _run(() async {});
  Future<void> _run(Future<void> Function() action) async {
    if (_busy || !mounted) return;
    setState(() { _busy = true; _error = null; });
    try {
      final service = ref.read(telegramTdlibServiceProvider);
      await action();
      final list = await service.listProxies();
      if (mounted) setState(() => _proxies = list);
    } catch (_) {
      if (mounted) setState(() => _error = 'عملیات پروکسی ناموفق بود. اتصال یا مشخصات را بررسی کن.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.read(telegramTdlibServiceProvider);
    return Scaffold(appBar: AppBar(title: const Text('اتصال تلگرام'), actions: [
      IconButton(tooltip: 'به‌روزرسانی', onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
    ]), body: ListView(padding: const EdgeInsets.all(14), children: [
      const Text('پروکسی را فقط از منبع مورد اعتماد وارد کن. کلید و رمز عبور در این فهرست نمایش داده نمی‌شوند.'),
      if (_busy) const LinearProgressIndicator(),
      if (_error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      Card(child: ListTile(leading: const Icon(Icons.public), title: const Text('اتصال مستقیم'),
        trailing: Icon(_proxies.any((p) => p['enabled'] == true) ? Icons.radio_button_unchecked : Icons.radio_button_checked),
        onTap: _busy ? null : () => _run(() => service.switchProxy(null)))),
      for (final p in _proxies) Card(child: ListTile(
        leading: Icon(p['enabled'] == true ? Icons.radio_button_checked : Icons.radio_button_unchecked),
        title: Text('${p['server']}:${p['port']}', textDirection: TextDirection.ltr),
        subtitle: Text(p['type'] == 'proxyTypeMtproto' ? 'MTProto' : p['type'] == 'proxyTypeSocks5' ? 'SOCKS5' : 'Proxy'),
        onTap: _busy ? null : () => _run(() => service.switchProxy(p['id'] as int)),
        trailing: IconButton(tooltip: 'حذف پروکسی', onPressed: _busy ? null : () async {
          final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('حذف پروکسی؟'), actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
          ]));
          if (yes == true) await _run(() => service.removeProxy(p['id'] as int));
        }, icon: const Icon(Icons.delete_outline)),
      )),
      const SizedBox(height: 12),
      FilledButton.icon(icon: const Icon(Icons.add), label: const Text('پروکسی جدید'), onPressed: _busy ? null : () async {
        final data = await showDialog<_ProxyInput>(context: context, builder: (_) => const _ProxyDialog());
        if (data != null) await _run(() => service.addProxy(server: data.server, port: data.port, mtproto: data.mtproto, secret: data.secret, username: data.username, password: data.password));
      }),
    ]));
  }
}
class _ProxyInput {
  const _ProxyInput(this.server, this.port, this.mtproto, this.secret, this.username, this.password);
  final String server, secret, username, password;
  final int port;
  final bool mtproto;
}
class _ProxyDialog extends StatefulWidget {
  const _ProxyDialog();
  @override
  State<_ProxyDialog> createState() => _ProxyDialogState();
}
class _ProxyDialogState extends State<_ProxyDialog> {
  final _host = TextEditingController(), _port = TextEditingController(text: '443'), _secret = TextEditingController(), _user = TextEditingController(), _password = TextEditingController();
  bool _mtproto = true;
  String? _error;
  @override
  void dispose() { for (final c in [_host, _port, _secret, _user, _password]) { c.dispose(); } super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(title: const Text('پروکسی جدید'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
    SegmentedButton<bool>(segments: const [ButtonSegment(value: true, label: Text('MTProto')), ButtonSegment(value: false, label: Text('SOCKS5'))], selected: {_mtproto}, onSelectionChanged: (v) => setState(() => _mtproto = v.first)),
    TextField(controller: _host, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'سرور')),
    TextField(controller: _port, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'درگاه')),
    if (_mtproto) TextField(controller: _secret, obscureText: true, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'Secret'))
    else ...[
      TextField(controller: _user, decoration: const InputDecoration(labelText: 'نام کاربری (اختیاری)')),
      TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'رمز عبور (اختیاری)')),
    ],
    if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
  ])), actions: [
    TextButton(onPressed: () => Navigator.pop(context), child: const Text('لغو')),
    FilledButton(onPressed: () {
      final port = int.tryParse(_port.text.trim());
      final secret = _secret.text.trim();
      if (_host.text.trim().isEmpty || port == null || port < 1 || port > 65535 || (_mtproto && (secret.isEmpty || secret.length.isOdd || !RegExp(r'^[a-fA-F0-9]+$').hasMatch(secret)))) {
        setState(() => _error = 'مشخصات معتبر وارد کن.'); return;
      }
      Navigator.pop(context, _ProxyInput(_host.text.trim(), port, _mtproto, secret, _user.text, _password.text));
    }, child: const Text('ذخیره')),
  ]);
}
