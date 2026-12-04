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
    _applyImageCacheLimit();
    notifyListeners();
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
