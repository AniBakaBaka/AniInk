import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/manga.dart';
import '../models/manga_detail.dart';
import 'source_provider.dart';

final popularMangaProvider =
    FutureProvider.family<List<Manga>, int>((ref, page) async {
  final adapter = ref.watch(currentAdapterProvider);
  return adapter.getPopular(page: page);
});

final latestMangaProvider =
    FutureProvider.family<List<Manga>, int>((ref, page) async {
  final adapter = ref.watch(currentAdapterProvider);
  return adapter.getLatest(page: page);
});

final searchMangaProvider =
    FutureProvider.family<List<Manga>, SearchQuery>((ref, query) async {
  if (query.keyword.isEmpty) return [];
  final adapter = ref.watch(currentAdapterProvider);
  return adapter.search(query.keyword, page: query.page);
});

final mangaDetailProvider =
    FutureProvider.family<MangaDetail, MangaDetailQuery>((ref, query) async {
  final adapter = ref.watch(adapterRegistryProvider).requireAdapter(query.sourceId);
  return adapter.getMangaDetail(query.mangaId);
});

final chapterPagesProvider =
    FutureProvider.family<List<String>, ChapterPagesQuery>((ref, query) async {
  final adapter = ref.watch(adapterRegistryProvider).requireAdapter(query.sourceId);
  return adapter.getChapterPages(query.chapterId);
});

class SearchQuery {
  final String keyword;
  final int page;

  const SearchQuery({required this.keyword, this.page = 1});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchQuery &&
          runtimeType == other.runtimeType &&
          keyword == other.keyword &&
          page == other.page;

  @override
  int get hashCode => keyword.hashCode ^ page.hashCode;
}

class MangaDetailQuery {
  final String sourceId;
  final String mangaId;

  const MangaDetailQuery({required this.sourceId, required this.mangaId});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MangaDetailQuery &&
          runtimeType == other.runtimeType &&
          sourceId == other.sourceId &&
          mangaId == other.mangaId;

  @override
  int get hashCode => sourceId.hashCode ^ mangaId.hashCode;
}

class ChapterPagesQuery {
  final String sourceId;
  final String chapterId;

  const ChapterPagesQuery({required this.sourceId, required this.chapterId});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChapterPagesQuery &&
          runtimeType == other.runtimeType &&
          sourceId == other.sourceId &&
          chapterId == other.chapterId;

  @override
  int get hashCode => sourceId.hashCode ^ chapterId.hashCode;
}
