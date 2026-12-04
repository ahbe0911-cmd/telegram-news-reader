import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:xml/xml.dart';

/// Metadata-only central directory reading; no paths are extracted to disk.
/// ZIP64, multi-volume and encrypted entries are not previewed.
final class ZipPreviewEntry {
  const ZipPreviewEntry(this.name, this.size, this.compressedSize, this.method, this.flags, this.offset);
  final String name;
  final int size, compressedSize, method, flags, offset;
}

List<ZipPreviewEntry> _entries(Uint8List bytes) {
  final b = ByteData.sublistView(bytes);
  int u16(int o) => b.getUint16(o, Endian.little);
  int u32(int o) => b.getUint32(o, Endian.little);
  var eocd = -1;
  for (var i = bytes.length - 22; i >= 0 && i >= bytes.length - 65557; i--) {
    if (u32(i) == 0x06054b50 && i + 22 + u16(i + 20) == bytes.length) {
      eocd = i; break;
    }
  }
  if (eocd < 0 || u16(eocd + 4) != 0 || u16(eocd + 6) != 0) {
    throw const FormatException('ساختار ZIP قابل پیش‌نمایش نیست.');
  }
  final count = u16(eocd + 10);
  final length = u32(eocd + 12);
  var offset = u32(eocd + 16);
  final end = offset + length;
  if (count > 5000 || end > eocd || u16(eocd + 8) != count) {
    throw const FormatException('آرشیو بیش از سقف پیش‌نمایش است.');
  }
  final entries = <ZipPreviewEntry>[];
  for (var i = 0; i < count; i++) {
    if (offset + 46 > end || u32(offset) != 0x02014b50) throw const FormatException('فهرست ZIP نامعتبر است.');
    final nameLength = u16(offset + 28);
    final next = offset + 46 + nameLength + u16(offset + 30) + u16(offset + 32);
    if (next > end) throw const FormatException('فهرست ZIP ناقص است.');
    final name = utf8.decode(bytes.sublist(offset + 46, offset + 46 + nameLength), allowMalformed: true);
    entries.add(ZipPreviewEntry(name, u32(offset + 24), u32(offset + 20),
      u16(offset + 10), u16(offset + 8), u32(offset + 42)));
    offset = next;
  }
  return entries;
}

Future<Uint8List> _readBounded(String path) async {
  final file = File(path);
  if (await file.length() > 32 * 1024 * 1024) {
    throw const FormatException('سقف پیش‌نمایش آرشیو ۳۲ مگابایت است.');
  }
  return file.readAsBytes();
}

Future<List<ZipPreviewEntry>> listZipForPreview(String path) async => _entries(await _readBounded(path));

final class _LimitedSink extends ByteConversionSinkBase {
  _LimitedSink(this.limit);
  final int limit;
  final BytesBuilder builder = BytesBuilder(copy: false);
  @override
  void add(List<int> chunk) {
    if (builder.length + chunk.length > limit) throw const FormatException('حجم محتوای فشرده بیش از حد مجاز است.');
    builder.add(chunk);
  }
  @override
  void close() {}
}

Uint8List _readEntry(Uint8List bytes, ZipPreviewEntry entry) {
  const maxBytes = 2 * 1024 * 1024;
  if (entry.flags & 1 != 0 || entry.size > maxBytes || entry.offset + 30 > bytes.length) {
    throw const FormatException('محتوای فشرده قابل پیش‌نمایش نیست.');
  }
  final b = ByteData.sublistView(bytes);
  final o = entry.offset;
  if (b.getUint32(o, Endian.little) != 0x04034b50) throw const FormatException('سربرگ نامعتبر است.');
  final start = o + 30 + b.getUint16(o + 26, Endian.little) + b.getUint16(o + 28, Endian.little);
  final end = start + entry.compressedSize;
  if (end > bytes.length) throw const FormatException('محتوای ناقص.');
  if (entry.method == 0) {
    if (entry.compressedSize != entry.size) throw const FormatException('اندازه محتوا نامعتبر است.');
    return Uint8List.sublistView(bytes, start, end);
  }
  if (entry.method != 8) throw const FormatException('روش فشرده‌سازی پشتیبانی نمی‌شود.');
  final sink = _LimitedSink(maxBytes);
  final decoder = ZLibDecoder(raw: true).startChunkedConversion(sink);
  for (var i = start; i < end; i += 8192) {
    decoder.add(bytes.sublist(i, (i + 8192).clamp(start, end).toInt()));
  }
  decoder.close();
  final result = sink.builder.takeBytes();
  if (result.length != entry.size) throw const FormatException('اندازه محتوای بازشده نامعتبر است.');
  return result;
}

/// Text-only PPTX preview. XML and decompressed output have strict bounds.
Future<List<String>> decodePptxForPreview(String path) async {
  final bytes = await _readBounded(path);
  final pattern = RegExp(r'^ppt/slides/slide(\d+)\.xml$');
  final slides = _entries(bytes).where((entry) => pattern.hasMatch(entry.name)).toList()
    ..sort((a, b) => int.parse(pattern.firstMatch(a.name)!.group(1)!)
      .compareTo(int.parse(pattern.firstMatch(b.name)!.group(1)!)));
  if (slides.isEmpty) throw const FormatException('اسلاید معتبری پیدا نشد.');
  final result = <String>[];
  for (final entry in slides.take(80)) {
    final xml = utf8.decode(_readEntry(bytes, entry));
    if (xml.contains('<!DOCTYPE') || xml.contains('<!ENTITY')) throw const FormatException('XML نامعتبر است.');
    final document = XmlDocument.parse(xml);
    final text = document.descendants.whereType<XmlElement>()
      .where((element) => element.name.local == 't' && element.name.prefix == 'a')
      .map((element) => element.innerText).join('\n');
    result.add(text.length > 20000 ? text.substring(0, 20000) : text);
  }
  return result;
}
