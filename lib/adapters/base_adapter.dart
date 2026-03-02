import '../models/manga.dart';
import '../models/manga_detail.dart';
import '../models/manga_source.dart';

enum MangaSortType {
  popular('热门', '按人气排序'),
  latest('最新', '按更新时间排序'),
  rating('评分', '按评分排序'),
  newest('新作', '按上架时间排序');

  final String label;
  final String description;
  const MangaSortType(this.label, this.description);
}

abstract class MangaAdapter {
  String get name;
  String get identifier;
  String get baseUrl;
  String get iconUrl;
  String get language;
  bool get supportsLatest;

  MangaSource get source => MangaSource(
        id: identifier,
        name: name,
        baseUrl: baseUrl,
        iconUrl: iconUrl,
        language: language,
        supportsLatest: supportsLatest,
      );

  Map<String, String> get headers => {};

  Map<String, String> get imageHeaders => headers;

  List<MangaSortType> get supportedSortTypes => [
        MangaSortType.popular,
        if (supportsLatest) MangaSortType.latest,
      ];

  Future<List<Manga>> getList(MangaSortType sortType, {int page = 1}) {
    switch (sortType) {
      case MangaSortType.popular:
        return getPopular(page: page);
      case MangaSortType.latest:
        return getLatest(page: page);
      case MangaSortType.rating:
      case MangaSortType.newest:
        return getPopular(page: page);
    }
  }

  Future<List<Manga>> getPopular({int page = 1});

  Future<List<Manga>> getLatest({int page = 1});

  Future<List<Manga>> search(String query, {int page = 1});

  Future<MangaDetail> getMangaDetail(String mangaId);

  Future<List<String>> getChapterPages(String chapterId);
}
