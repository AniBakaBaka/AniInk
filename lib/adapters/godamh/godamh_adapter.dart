import 'dart:convert';
import '../../core/network/http_client.dart';
import '../../models/manga.dart';
import '../../models/manga_detail.dart';
import '../../models/chapter.dart';
import '../base_adapter.dart';
import 'package:html/parser.dart' as html_parser;

class GodamhAdapter extends MangaAdapter {
  final _http = HttpClient();

  static const _webBaseUrl = 'https://godamh.com';
  static const _apiBaseUrl = 'https://api-get-v3.mgsearcher.com';
  static const _imageCdn = 'https://t40-1-4.g-mh.online';
  static const _coverProxy = 'https://pro-api.mgsearcher.com/_next/image';

  @override
  String get name => 'GoDa漫画';

  @override
  String get identifier => 'godamh';

  @override
  String get baseUrl => _webBaseUrl;

  @override
  String get iconUrl => '';

  @override
  String get language => 'zh';

  @override
  bool get supportsLatest => true;

  @override
  Map<String, String> get headers => {
        'Referer': _webBaseUrl,
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
      };

  @override
  Map<String, String> get imageHeaders => {
        'Referer': 'https://pro-api.mgsearcher.com/',
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
      };

  Future<String> _getHtml(String path,
      {Map<String, dynamic>? queryParameters}) async {
    final response = await _http.get(
      '$_webBaseUrl$path',
      queryParameters: queryParameters,
      headers: headers,
    );
    return response.data as String;
  }

  Future<Map<String, dynamic>> _getApi(
      String path, Map<String, dynamic> queryParameters) async {
    final response = await _http.get(
      '$_apiBaseUrl$path',
      queryParameters: queryParameters,
      headers: headers,
    );
    final data = response.data;
    if (data is String) {
      return jsonDecode(data) as Map<String, dynamic>;
    }
    return data as Map<String, dynamic>;
  }

  @override
  Future<List<Manga>> getPopular({int page = 1}) async {
    final html = await _getHtml('/hots/page/$page');
    return _parseMangaList(html);
  }

  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final html = await _getHtml('/newss/page/$page');
    return _parseMangaList(html);
  }

  @override
  Future<List<Manga>> search(String query, {int page = 1}) async {
    final encodedQuery = Uri.encodeComponent(query);
    final html =
        await _getHtml('/s/$encodedQuery', queryParameters: {'page': page});
    return _parseMangaList(html);
  }

  @override
  Future<MangaDetail> getMangaDetail(String mangaId) async {
    final html = await _getHtml('/manga/$mangaId');
    final mid = _extractMid(html);
    final author = _extractAuthor(html);

    final apiResponse = await _getApi('/api/manga/get', {'mid': mid});
    if (apiResponse['code'] != 200) {
      throw Exception('API 返回错误: ${apiResponse['code']}');
    }
    return _parseApiMangaDetail(mangaId, mid, author, apiResponse);
  }

  @override
  Future<List<String>> getChapterPages(String chapterId) async {
    final separatorIndex = chapterId.indexOf(':');
    if (separatorIndex == -1) {
      throw ArgumentError('无效的 chapterId 格式: $chapterId');
    }
    final mid = chapterId.substring(0, separatorIndex);
    final cid = chapterId.substring(separatorIndex + 1);

    final apiResponse =
        await _getApi('/api/chapter/getinfo', {'m': mid, 'c': cid});
    if (apiResponse['code'] != 200) {
      throw Exception('API 返回错误: ${apiResponse['code']}');
    }
    return _parseChapterImages(apiResponse);
  }

  /// 解析漫画列表（热门/最新/搜索页通用）
  /// 卡片结构: a[href="/manga/{slug}"] > div > (img + h3)
  List<Manga> _parseMangaList(String html) {
    final document = html_parser.parse(html);
    final links = document.querySelectorAll('a[href^="/manga/"]');
    final mangas = <Manga>[];
    final seen = <String>{};

    for (final link in links) {
      final href = link.attributes['href'] ?? '';
      final slugMatch = RegExp(r'^/manga/([^/]+)$').firstMatch(href);
      if (slugMatch == null) continue;
      final slug = slugMatch.group(1)!;
      if (seen.contains(slug)) continue;

      final h3 = link.querySelector('h3');
      if (h3 == null) continue;
      final title = h3.text.trim();
      if (title.isEmpty) continue;

      final img = link.querySelector('img');
      final rawSrc = img?.attributes['src'] ?? '';
      final coverUrl = _normalizeCoverUrl(rawSrc);

      seen.add(slug);
      mangas.add(Manga(
        id: slug,
        title: title,
        coverUrl: coverUrl,
        sourceId: identifier,
      ));
    }

    return mangas;
  }

  /// 将封面 URL 通过代理加载，避免 cncover.godamanga.online 的 Cloudflare 拦截
  /// 代理格式: https://pro-api.mgsearcher.com/_next/image?url={encoded}&w=250&q=60
  String _proxyCoverUrl(String imageUrl) {
    if (imageUrl.isEmpty) return imageUrl;
    // 已经是代理 URL 则直接返回
    if (imageUrl.contains('_next/image')) return imageUrl;
    final encoded = Uri.encodeComponent(imageUrl);
    return '$_coverProxy?url=$encoded&w=250&q=60';
  }

  /// 标准化封面 URL：保留代理 URL 或对需要保护的域名包裹代理
  String _normalizeCoverUrl(String imgSrc) {
    if (imgSrc.isEmpty) return imgSrc;
    // 已经是代理 URL，保留不变
    if (imgSrc.contains('_next/image')) return imgSrc;
    // 对被保护的域名通过代理加载
    if (imgSrc.contains('godamanga.online') ||
        imgSrc.contains('godamanga.com')) {
      return _proxyCoverUrl(imgSrc);
    }
    return imgSrc;
  }

  /// 从详情页 HTML 提取数字漫画 ID (mid)
  /// 来源: 下载链接 cloudme.one/refs/{mid}
  String _extractMid(String html) {
    final regex = RegExp(r'cloudme\.one/refs/(\d+)');
    final match = regex.firstMatch(html);
    if (match != null) return match.group(1)!;
    throw Exception('无法从页面提取漫画 ID');
  }

  /// 从详情页 HTML 的 JSON-LD 结构化数据中提取作者
  String _extractAuthor(String html) {
    final doc = html_parser.parse(html);
    final jsonLdEl = doc.querySelector('script[type="application/ld+json"]');
    if (jsonLdEl != null) {
      try {
        final data = jsonDecode(jsonLdEl.text) as Map<String, dynamic>;
        final authors = data['author'] as List<dynamic>?;
        if (authors != null && authors.isNotEmpty) {
          return authors
              .map((a) => (a as Map<String, dynamic>)['name'] as String? ?? '')
              .where((n) => n.isNotEmpty)
              .join(', ');
        }
      } catch (_) {}
    }
    return '';
  }

  /// 从 API 响应解析漫画详情和章节列表
  MangaDetail _parseApiMangaDetail(String slug, String mid, String author,
      Map<String, dynamic> apiResponse) {
    final data = apiResponse['data'] as Map<String, dynamic>;

    final title = data['title'] as String? ?? '';
    final rawCover = data['cover'] as String? ?? '';
    final cover = _normalizeCoverUrl(rawCover);
    final desc = (data['desc'] as String? ?? '').replaceAll(r'\n', '\n');
    final statusCode = data['status'] as String? ?? '';
    final statusText =
        statusCode == '0' ? '連載中' : (statusCode == '1' ? '已完結' : '');

    final tagsM = data['tagsM'] as Map<String, dynamic>?;
    final tagsData = tagsM?['data'] as List<dynamic>? ?? [];
    final tags = tagsData
        .map((t) {
          final attrs = (t as Map<String, dynamic>)['attributes']
              as Map<String, dynamic>?;
          return attrs?['name'] as String? ?? '';
        })
        .where((t) => t.isNotEmpty)
        .toList();

    final chaptersJson = data['chapters'] as List<dynamic>? ?? [];
    final chapters = <Chapter>[];

    for (int i = 0; i < chaptersJson.length; i++) {
      final ch = chaptersJson[i] as Map<String, dynamic>;
      final chId = ch['id'] as String? ?? '';
      final attrs = ch['attributes'] as Map<String, dynamic>? ?? {};
      final chTitle = attrs['title'] as String? ?? '';

      if (chId.isEmpty || chTitle.isEmpty) continue;

      chapters.add(Chapter(
        id: '$mid:$chId',
        title: chTitle,
        index: i,
        mangaId: slug,
        sourceId: identifier,
      ));
    }

    return MangaDetail(
      manga: Manga(
        id: slug,
        title: title,
        coverUrl: cover,
        author: author,
        description: desc,
        sourceId: identifier,
        tags: tags,
        status: statusText,
      ),
      chapters: chapters,
    );
  }

  /// 从 API 响应解析章节图片列表
  /// API 返回相对路径，需拼接 CDN 基地址
  List<String> _parseChapterImages(Map<String, dynamic> apiResponse) {
    final data = apiResponse['data'] as Map<String, dynamic>?;
    if (data == null) return [];
    final info = data['info'] as Map<String, dynamic>?;
    if (info == null) return [];
    final imagesData = info['images'] as Map<String, dynamic>?;
    if (imagesData == null) return [];

    final imagesList = imagesData['images'] as List<dynamic>? ?? [];
    return imagesList
        .map((img) {
          final url = (img as Map<String, dynamic>)['url'] as String? ?? '';
          if (url.isEmpty) return '';
          return url.startsWith('http') ? url : '$_imageCdn$url';
        })
        .where((url) => url.isNotEmpty)
        .toList();
  }
}
