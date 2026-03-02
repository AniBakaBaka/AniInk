import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/manga.dart';
import '../../models/reading_history.dart';

class LocalStorage {
  static const String _favoritesBox = 'favorites';
  static const String _historyBox = 'history';
  static const String _settingsBox = 'settings';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<String>(_favoritesBox);
    await Hive.openBox<String>(_historyBox);
    await Hive.openBox<dynamic>(_settingsBox);
  }

  // ── Favorites ──

  static Box<String> get _favorites => Hive.box<String>(_favoritesBox);

  static List<Manga> getFavorites() {
    return _favorites.values.map((json) {
      return Manga.fromJson(jsonDecode(json) as Map<String, dynamic>);
    }).toList();
  }

  static bool isFavorite(String sourceId, String mangaId) {
    return _favorites.containsKey('${sourceId}_$mangaId');
  }

  static Future<void> addFavorite(Manga manga) async {
    await _favorites.put(
      '${manga.sourceId}_${manga.id}',
      jsonEncode(manga.toJson()),
    );
  }

  static Future<void> removeFavorite(String sourceId, String mangaId) async {
    await _favorites.delete('${sourceId}_$mangaId');
  }

  static Future<void> toggleFavorite(Manga manga) async {
    if (isFavorite(manga.sourceId, manga.id)) {
      await removeFavorite(manga.sourceId, manga.id);
    } else {
      await addFavorite(manga);
    }
  }

  // ── History ──

  static Box<String> get _history => Hive.box<String>(_historyBox);

  static List<ReadingHistory> getHistory() {
    final list = _history.values.map((json) {
      return ReadingHistory.fromJson(jsonDecode(json) as Map<String, dynamic>);
    }).toList();
    list.sort((a, b) => b.readTime.compareTo(a.readTime));
    return list;
  }

  static ReadingHistory? getLastRead(String sourceId, String mangaId) {
    final key = '${sourceId}_$mangaId';
    final json = _history.get(key);
    if (json == null) return null;
    return ReadingHistory.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  static Future<void> saveHistory(ReadingHistory history) async {
    final key = '${history.sourceId}_${history.mangaId}';
    await _history.put(key, jsonEncode(history.toJson()));
  }

  static Future<void> removeHistory(String sourceId, String mangaId) async {
    await _history.delete('${sourceId}_$mangaId');
  }

  static Future<void> clearHistory() async {
    await _history.clear();
  }

  // ── Settings ──

  static Box<dynamic> get _settings => Hive.box<dynamic>(_settingsBox);

  static T? getSetting<T>(String key, {T? defaultValue}) {
    return _settings.get(key, defaultValue: defaultValue) as T?;
  }

  static Future<void> setSetting<T>(String key, T value) async {
    await _settings.put(key, value);
  }
}
