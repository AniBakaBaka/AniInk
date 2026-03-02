import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/reading_history.dart';
import '../core/storage/local_storage.dart';

final readingHistoryProvider =
    StateNotifierProvider<ReadingHistoryNotifier, List<ReadingHistory>>((ref) {
  return ReadingHistoryNotifier();
});

class ReadingHistoryNotifier extends StateNotifier<List<ReadingHistory>> {
  ReadingHistoryNotifier() : super([]) {
    _load();
  }

  void _load() {
    state = LocalStorage.getHistory();
  }

  Future<void> saveProgress({
    required String mangaId,
    required String sourceId,
    required String mangaTitle,
    required String coverUrl,
    required String chapterId,
    required String chapterTitle,
    required int pageIndex,
  }) async {
    await LocalStorage.saveHistory(ReadingHistory(
      mangaId: mangaId,
      sourceId: sourceId,
      mangaTitle: mangaTitle,
      coverUrl: coverUrl,
      chapterId: chapterId,
      chapterTitle: chapterTitle,
      pageIndex: pageIndex,
      readTime: DateTime.now(),
    ));
    _load();
  }

  Future<void> remove(String sourceId, String mangaId) async {
    await LocalStorage.removeHistory(sourceId, mangaId);
    _load();
  }

  Future<void> clearAll() async {
    await LocalStorage.clearHistory();
    _load();
  }
}

enum ReaderMode { vertical, horizontal }

final readerModeProvider =
    StateNotifierProvider<ReaderModeNotifier, ReaderMode>((ref) {
  return ReaderModeNotifier();
});

class ReaderModeNotifier extends StateNotifier<ReaderMode> {
  ReaderModeNotifier()
      : super(
          LocalStorage.getSetting<String>('reader_mode') == 'horizontal'
              ? ReaderMode.horizontal
              : ReaderMode.vertical,
        );

  void toggle() {
    state = state == ReaderMode.vertical
        ? ReaderMode.horizontal
        : ReaderMode.vertical;
    LocalStorage.setSetting('reader_mode', state.name);
  }
}
