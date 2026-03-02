import '../../core/network/http_client.dart';
import '../../models/manga.dart';
import '../../models/manga_detail.dart';
import '../../models/chapter.dart';
import '../base_adapter.dart';
import 'package:html/parser.dart' as html_parser;

class BaoziAdapter extends MangaAdapter {
  final _http = HttpClient();

  @override
  String get name => '包子漫画';

  @override
  String get identifier => 'baozi';

  static const _domains = [
    'https://www.baozimh.com',
    'https://cn.baozimh.com',
    'https://www.baozimhcn.com',
    'https://cn.baozimhcn.com',
  ];

  String _currentBaseUrl = _domains.first;

  @override
  String get baseUrl => _currentBaseUrl;

  @override
  String get iconUrl => '';

  @override
  String get language => 'zh';

  @override
  bool get supportsLatest => true;

  @override
  Map<String, String> get headers => {
        'Referer': _currentBaseUrl,
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
      };

  /// 带域名回退的 GET 请求，自动记住可用域名
  Future<String> _get(String path,
      {Map<String, dynamic>? queryParameters}) async {
    for (final domain in [_currentBaseUrl, ..._domains]) {
      if (domain != _currentBaseUrl &&
          domain == _domains.first &&
          _currentBaseUrl == _domains.first) continue;
      try {
        final response = await _http.get(
          '$domain$path',
          queryParameters: queryParameters,
          headers: {...headers, 'Referer': domain},
        );
        if (response.data is String && (response.data as String).isNotEmpty) {
          _currentBaseUrl = domain;
          return response.data as String;
        }
      } catch (_) {}
    }
    throw Exception('所有域名均无法访问: $path');
  }

  @override
  Future<List<Manga>> getPopular({int page = 1}) async {
    final html = await _get('/classify', queryParameters: {
      'page': page,
      'type': 'all',
      'region': 'all',
      'state': 'all',
    });
    return _parseMangaList(html);
  }

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final html = await _get('/list/new', queryParameters: {'page': page});
    return _parseMangaList(html);
  }

  @override
  Future<List<Manga>> search(String query, {int page = 1}) async {
    final html =
        await _get('/search', queryParameters: {'q': query, 'page': page});
    return _parseMangaList(html);
  }

  @override
  Future<MangaDetail> getMangaDetail(String mangaId) async {
    final html = await _get('/comic/$mangaId');
    return _parseMangaDetail(mangaId, html);
  }

  @override
  Future<List<String>> getChapterPages(String chapterId) async {
    // chapterId 格式: mangaId/sectionSlot/chapterSlot
    final parts = chapterId.split('/');
    if (parts.length < 3) {
      throw ArgumentError('无效的 chapterId 格式: $chapterId');
    }
    final mangaId = parts.sublist(0, parts.length - 2).join('/');
    final section = parts[parts.length - 2];
    final chapter = parts[parts.length - 1];

    final html =
        await _get('/comic/chapter/$mangaId/${section}_$chapter.html');
    return _parseChapterPages(html);
  }

  /// 解析漫画列表页（分类/最新/搜索共用）
  /// 页面结构: .comics-card > a.comics-card__poster[href] > amp-img[src]
  ///                        > .comics-card__title > h3
  List<Manga> _parseMangaList(String html) {
    final document = html_parser.parse(html);
    final items = document.querySelectorAll('.comics-card');
    final mangas = <Manga>[];

    for (final item in items) {
      final linkEl = item.querySelector('a');
      if (linkEl == null) continue;

      final href = linkEl.attributes['href'] ?? '';
      final id = href.replaceAll(RegExp(r'.*/comic/'), '').replaceAll('/', '');
      if (id.isEmpty) continue;

      final imgEl = item.querySelector('amp-img');
      final title = item.querySelector('.comics-card__title')?.text.trim() ??
          imgEl?.attributes['alt'] ??
          '';
      if (title.isEmpty) continue;

      mangas.add(Manga(
        id: id,
        title: title,
        coverUrl: imgEl?.attributes['src'] ?? '',
        sourceId: identifier,
      ));
    }

    return mangas;
  }

  /// 解析漫画详情页
  /// 章节链接: a[href*="page_direct"] → /user/page_direct?comic_id=X&section_slot=S&chapter_slot=C
  /// 阅读 URL: /comic/chapter/{mangaId}/{section}_{chapter}.html
  MangaDetail _parseMangaDetail(String mangaId, String html) {
    final document = html_parser.parse(html);

    final title =
        document.querySelector('.comics-detail__title')?.text.trim() ?? '';
    final author =
        document.querySelector('.comics-detail__author')?.text.trim() ?? '';
    final desc =
        document.querySelector('.comics-detail__desc')?.text.trim() ?? '';
    final coverEl = document.querySelector('.de-info__box amp-img') ??
        document.querySelector('.comics-detail amp-img');
    final cover = coverEl?.attributes['src'] ?? '';
    final tags = document
        .querySelectorAll('.tag-list a, .tag-list .tag')
        .map((e) => e.text.trim())
        .toList();

    final chapterElements =
        document.querySelectorAll('a[href*="page_direct"][href*="chapter_slot"]');
    final chapterMap = <int, Chapter>{};
    final slotRegex = RegExp(r'chapter_slot=(\d+)');
    final sectionRegex = RegExp(r'section_slot=(\d+)');

    for (final el in chapterElements) {
      final href = el.attributes['href'] ?? '';
      final chTitle = el.text.trim();
      if (href.isEmpty || chTitle.isEmpty) continue;

      final slotMatch = slotRegex.firstMatch(href);
      if (slotMatch == null) continue;

      final chapterSlot = int.parse(slotMatch.group(1)!);
      if (chapterMap.containsKey(chapterSlot)) continue;

      final sectionMatch = sectionRegex.firstMatch(href);
      final sectionSlot =
          sectionMatch != null ? int.parse(sectionMatch.group(1)!) : 0;

      chapterMap[chapterSlot] = Chapter(
        id: '$mangaId/$sectionSlot/$chapterSlot',
        title: chTitle,
        index: chapterSlot,
        mangaId: mangaId,
        sourceId: identifier,
      );
    }

    final chapters = chapterMap.values.toList()
      ..sort((a, b) => a.index.compareTo(b.index));

    return MangaDetail(
      manga: Manga(
        id: mangaId,
        title: title,
        coverUrl: cover,
        author: author,
        description: desc,
        sourceId: identifier,
        tags: tags,
      ),
      chapters: chapters,
    );
  }

  /// 解析章节图片列表
  /// 页面结构: ul.comic-contain > amp-img.comic-contain__item[id^="chapter-img"][src]
  List<String> _parseChapterPages(String html) {
    final document = html_parser.parse(html);
    return document
        .querySelectorAll('amp-img[id^="chapter-img"]')
        .map((img) => img.attributes['src'] ?? '')
        .where((url) => url.startsWith('http'))
        .toList();
  }
}
