import 'dart:convert';
import '../../core/network/http_client.dart';
import '../../models/manga.dart';
import '../../models/manga_detail.dart';
import '../../models/chapter.dart';
import '../base_adapter.dart';

class MangaDexAdapter extends MangaAdapter {
  final _http = HttpClient();
  static const _apiBase = 'https://api.mangadex.org';

  @override
  String get name => 'MangaDex';

  @override
  String get identifier => 'mangadex';

  @override
  String get baseUrl => 'https://mangadex.org';

  @override
  String get iconUrl => '';

  @override
  String get language => 'en';

  @override
  bool get supportsLatest => true;

  @override
  List<MangaSortType> get supportedSortTypes => [
        MangaSortType.popular,
        MangaSortType.latest,
        MangaSortType.rating,
        MangaSortType.newest,
      ];

  @override
  Future<List<Manga>> getList(MangaSortType sortType, {int page = 1}) async {
    final orderKey = switch (sortType) {
      MangaSortType.popular => 'followedCount',
      MangaSortType.latest => 'latestUploadedChapter',
      MangaSortType.rating => 'rating',
      MangaSortType.newest => 'createdAt',
    };
    try {
      final response = await _http.get(
        '$_apiBase/manga',
        queryParameters: {
          'limit': 20,
          'offset': (page - 1) * 20,
          'order[$orderKey]': 'desc',
          'includes[]': 'cover_art',
          'contentRating[]': 'safe',
        },
      );
      return _parseMangaList(response.data);
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<Manga>> getPopular({int page = 1}) async {
    try {
      final response = await _http.get(
        '$_apiBase/manga',
        queryParameters: {
          'limit': 20,
          'offset': (page - 1) * 20,
          'order[followedCount]': 'desc',
          'includes[]': 'cover_art',
          'contentRating[]': 'safe',
        },
      );
      return _parseMangaList(response.data);
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    try {
      final response = await _http.get(
        '$_apiBase/manga',
        queryParameters: {
          'limit': 20,
          'offset': (page - 1) * 20,
          'order[latestUploadedChapter]': 'desc',
          'includes[]': 'cover_art',
          'contentRating[]': 'safe',
        },
      );
      return _parseMangaList(response.data);
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<Manga>> search(String query, {int page = 1}) async {
    try {
      final response = await _http.get(
        '$_apiBase/manga',
        queryParameters: {
          'title': query,
          'limit': 20,
          'offset': (page - 1) * 20,
          'includes[]': 'cover_art',
          'contentRating[]': 'safe',
        },
      );
      return _parseMangaList(response.data);
    } catch (e) {
      return [];
    }
  }

  @override
  Future<MangaDetail> getMangaDetail(String mangaId) async {
    try {
      final detailResp = await _http.get(
        '$_apiBase/manga/$mangaId',
        queryParameters: {'includes[]': 'cover_art'},
      );

      final chaptersResp = await _http.get(
        '$_apiBase/manga/$mangaId/feed',
        queryParameters: {
          'limit': 500,
          'offset': 0,
          'order[chapter]': 'asc',
          'translatedLanguage[]': 'en',
        },
      );

      return _parseDetail(mangaId, detailResp.data, chaptersResp.data);
    } catch (e) {
      return MangaDetail(
        manga: Manga(id: mangaId, title: '', sourceId: identifier),
        chapters: [],
      );
    }
  }

  @override
  Future<List<String>> getChapterPages(String chapterId) async {
    try {
      final response = await _http.get('$_apiBase/at-home/server/$chapterId');
      final Map<String, dynamic> json =
          response.data is String ? jsonDecode(response.data) : response.data;
      final baseUrlStr = json['baseUrl'] as String? ?? '';
      final hash = json['chapter']?['hash'] as String? ?? '';
      final data = (json['chapter']?['data'] as List?) ?? [];
      return data.map((f) => '$baseUrlStr/data/$hash/$f').toList();
    } catch (e) {
      return [];
    }
  }

  List<Manga> _parseMangaList(dynamic data) {
    final mangas = <Manga>[];
    try {
      final Map<String, dynamic> json =
          data is String ? jsonDecode(data) : data;
      final results = json['data'] as List? ?? [];
      for (final item in results) {
        final attrs = item['attributes'] ?? {};
        final id = item['id'] ?? '';
        final titleMap = attrs['title'] as Map<String, dynamic>? ?? {};
        final title = titleMap['en'] ?? titleMap.values.firstOrNull ?? '';
        final descMap = attrs['description'] as Map<String, dynamic>? ?? {};
        final desc = descMap['en'] ?? '';
        final tags = (attrs['tags'] as List?)
                ?.map((t) {
                  final n = t['attributes']?['name'] as Map?;
                  return (n?['en'] ?? '') as String;
                })
                .where((s) => s.isNotEmpty)
                .toList() ??
            [];
        final status = attrs['status'] ?? '';

        String coverUrl = '';
        final rels = item['relationships'] as List? ?? [];
        for (final rel in rels) {
          if (rel['type'] == 'cover_art') {
            final fileName = rel['attributes']?['fileName'] ?? '';
            if (fileName.isNotEmpty) {
              coverUrl = 'https://uploads.mangadex.org/covers/$id/$fileName.256.jpg';
            }
          }
        }

        mangas.add(Manga(
          id: id,
          title: title,
          coverUrl: coverUrl,
          description: desc,
          sourceId: identifier,
          tags: tags,
          status: status,
        ));
      }
    } catch (_) {}
    return mangas;
  }

  MangaDetail _parseDetail(
      String mangaId, dynamic detailData, dynamic chaptersData) {
    final Map<String, dynamic> detailJson =
        detailData is String ? jsonDecode(detailData) : detailData;
    final Map<String, dynamic> chaptersJson =
        chaptersData is String ? jsonDecode(chaptersData) : chaptersData;

    final item = detailJson['data'] ?? {};
    final attrs = item['attributes'] ?? {};
    final titleMap = attrs['title'] as Map<String, dynamic>? ?? {};
    final title = titleMap['en'] ?? titleMap.values.firstOrNull ?? '';
    final descMap = attrs['description'] as Map<String, dynamic>? ?? {};
    final desc = descMap['en'] ?? '';
    final tags = (attrs['tags'] as List?)
            ?.map((t) {
              final n = t['attributes']?['name'] as Map?;
              return (n?['en'] ?? '') as String;
            })
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];

    String coverUrl = '';
    final rels = item['relationships'] as List? ?? [];
    for (final rel in rels) {
      if (rel['type'] == 'cover_art') {
        final fileName = rel['attributes']?['fileName'] ?? '';
        if (fileName.isNotEmpty) {
          coverUrl =
              'https://uploads.mangadex.org/covers/$mangaId/$fileName.512.jpg';
        }
      }
    }

    final chapterList = <Chapter>[];
    final chData = chaptersJson['data'] as List? ?? [];
    for (var i = 0; i < chData.length; i++) {
      final ch = chData[i];
      final chAttrs = ch['attributes'] ?? {};
      final chNum = chAttrs['chapter'] ?? '${i + 1}';
      final chTitle = chAttrs['title'] ?? '';
      final displayTitle =
          chTitle.isNotEmpty ? '第$chNum话 $chTitle' : '第$chNum话';

      chapterList.add(Chapter(
        id: ch['id'] ?? '',
        title: displayTitle,
        index: i,
        mangaId: mangaId,
        sourceId: identifier,
      ));
    }

    return MangaDetail(
      manga: Manga(
        id: mangaId,
        title: title,
        coverUrl: coverUrl,
        description: desc,
        sourceId: identifier,
        tags: tags,
        status: attrs['status'] ?? '',
      ),
      chapters: chapterList,
    );
  }
}
