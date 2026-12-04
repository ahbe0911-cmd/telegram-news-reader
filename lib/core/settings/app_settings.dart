import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ReaderAppearance { light, dark, amoled }

class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();
  late final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  bool showImages = true;
  bool compactCards = true;
  bool dataSaver = false;
  bool rssFallbackEnabled = false;
  double newsTextScale = 1.0;
  double newsLineHeight = 1.65;
  int imageCacheMb = 64;
  ReaderAppearance appearance = ReaderAppearance.light;
  List<String> mutedKeywords = const [];
  bool collapseDuplicates = false;
  Map<String, List<String>> topicFolders = const {'فناوری': [], 'محلی': []};
  Set<String> readIds = const {};

  Future<void> load() async {
    showImages = await _prefs.getBool('display_images') ?? true;
    compactCards = await _prefs.getBool('compact_cards') ?? true;
    dataSaver = await _prefs.getBool('data_saver') ?? false;
    rssFallbackEnabled = await _prefs.getBool('rss_fallback') ?? false;
    newsTextScale = (await _prefs.getDouble('news_text_scale') ?? 1.0).clamp(0.85, 1.35).toDouble();
    final storedAppearance = await _prefs.getString('appearance');
    appearance = ReaderAppearance.values.firstWhere(
      (value) => value.name == storedAppearance, orElse: () => ReaderAppearance.light);
    newsLineHeight = (await _prefs.getDouble('news_line_height') ?? 1.65).clamp(1.35, 2.1).toDouble();
    imageCacheMb = (await _prefs.getInt('image_cache_mb') ?? 64).clamp(32, 128).toInt();
    mutedKeywords = List.unmodifiable(await _prefs.getStringList('muted_keywords') ?? []);
    collapseDuplicates = await _prefs.getBool('collapse_duplicates') ?? false;
    readIds = Set.unmodifiable(await _prefs.getStringList('read_ids') ?? []);
    final storedFolders = await _prefs.getString('topic_folders');
    if (storedFolders != null) {
      try {
        final data = jsonDecode(storedFolders) as Map<String, dynamic>;
        topicFolders = Map.unmodifiable(data.map((key, value) => MapEntry(key, List<String>.unmodifiable(value as List))));
      } catch (_) { /* Keep safe defaults for invalid legacy preferences. */ }
    }
    _applyImageCacheLimit();
    notifyListeners();
  }
  Future<void> setMutedKeywords(List<String> value) async {
    mutedKeywords = List.unmodifiable(value.map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().take(100));
    notifyListeners();
    await _prefs.setStringList('muted_keywords', mutedKeywords);
  }
  Future<void> setCollapseDuplicates(bool value) async {
    collapseDuplicates = value;
    notifyListeners();
    await _prefs.setBool('collapse_duplicates', value);
  }
  Future<void> saveTopicFolder(String name, List<String> channels, {String? previous}) async {
    final next = Map<String, List<String>>.of(topicFolders);
    if (previous != null) next.remove(previous);
    next[name.trim()] = List.unmodifiable(channels.toSet());
    topicFolders = Map.unmodifiable(next);
    notifyListeners();
    await _prefs.setString('topic_folders', jsonEncode(topicFolders));
  }
  Future<void> deleteTopicFolder(String name) async {
    topicFolders = Map.unmodifiable(Map<String, List<String>>.of(topicFolders)..remove(name));
    notifyListeners();
    await _prefs.setString('topic_folders', jsonEncode(topicFolders));
  }
  Future<void> markRead(String id) async {
    final next = {...readIds}..remove(id)..add(id);
    readIds = Set.unmodifiable(next.toList().reversed.take(2000).toList().reversed);
    notifyListeners();
    await _prefs.setStringList('read_ids', readIds.toList());
  }
  Future<void> setAppearance(ReaderAppearance value) async {
    appearance = value;
    notifyListeners();
    await _prefs.setString('appearance', value.name);
  }
  Future<void> setLineHeight(double value) async {
    newsLineHeight = value.clamp(1.35, 2.1).toDouble();
    notifyListeners();
    await _prefs.setDouble('news_line_height', newsLineHeight);
  }
  Future<void> setImageCacheMb(int value) async {
    imageCacheMb = value.clamp(32, 128).toInt();
    _applyImageCacheLimit();
    notifyListeners();
    await _prefs.setInt('image_cache_mb', imageCacheMb);
  }
  void _applyImageCacheLimit() {
    PaintingBinding.instance.imageCache.maximumSizeBytes = imageCacheMb * 1024 * 1024;
  }
  Future<void> setImages(bool value) async {
    showImages = value; notifyListeners();
    await _prefs.setBool('display_images', value);
  }
  Future<void> setCompact(bool value) async {
    compactCards = value; notifyListeners();
    await _prefs.setBool('compact_cards', value);
  }
  Future<void> setDataSaver(bool value) async {
    dataSaver = value; notifyListeners();
    await _prefs.setBool('data_saver', value);
  }
  Future<void> setRssFallback(bool value) async {
    rssFallbackEnabled = value;
    notifyListeners();
    await _prefs.setBool('rss_fallback', value);
  }
  Future<void> setTextScale(double value) async {
    newsTextScale = value.clamp(0.85, 1.35).toDouble(); notifyListeners();
    await _prefs.setDouble('news_text_scale', newsTextScale);
  }
  Future<void> reset() async {
    showImages = true; compactCards = true; dataSaver = false; newsTextScale = 1.0;
    appearance = ReaderAppearance.light; newsLineHeight = 1.65; imageCacheMb = 64;
    _applyImageCacheLimit();
    notifyListeners();
    await Future.wait([
      _prefs.remove('display_images'),
      _prefs.remove('compact_cards'),
      _prefs.remove('data_saver'),
      _prefs.remove('news_text_scale'),
      _prefs.remove('appearance'),
      _prefs.remove('news_line_height'),
      _prefs.remove('image_cache_mb'),
    ]);
  }
}
