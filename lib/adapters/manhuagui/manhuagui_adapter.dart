import 'dart:convert';

import 'package:html/parser.dart' as html_parser;

import '../../core/network/http_client.dart';
import '../../models/manga.dart';
import '../../models/manga_detail.dart';
import '../../models/chapter.dart';
import '../base_adapter.dart';
import 'lzstring.dart';

class ManhuaguiAdapter extends MangaAdapter {
  final _http = HttpClient();

  @override
  String get name => '看漫畫';

  @override
  String get identifier => 'manhuagui';

  @override
  String get baseUrl => 'https://tw.manhuagui.com';

  @override
  String get iconUrl => '';

  @override
  String get language => 'zh-tw';

  @override
  bool get supportsLatest => true;

  static const _imgCdnHost = 'https://eu.hamreus.com';

  @override
  Map<String, String> get headers => {
        'Referer': baseUrl,
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
      };

  @override
  Map<String, String> get imageHeaders => {
        ...headers,
        'Referer': 'https://tw.manhuagui.com/',
      };

  @override
  List<MangaSortType> get supportedSortTypes => [
        MangaSortType.popular,
        MangaSortType.latest,
        MangaSortType.rating,
        MangaSortType.newest,
      ];

  @override
  Future<List<Manga>> getList(MangaSortType sortType, {int page = 1}) async {
    final key = switch (sortType) {
      MangaSortType.popular => 'view',
      MangaSortType.latest => 'update',
      MangaSortType.rating => 'rate',
      MangaSortType.newest => 'date',
    };
    final suffix = page > 1 ? '_p$page' : '';
    final html = await _get('/list/$key$suffix.html');
    return _parseComicCards(html);
  }

  Future<String> _get(String path) async {
    final response = await _http.get(
      '$baseUrl$path',
      headers: headers,
    );
    return response.data as String;
  }

  // ---------------------------------------------------------------------------
  // 热门 / 排行
  // ---------------------------------------------------------------------------
  @override
  Future<List<Manga>> getPopular({int page = 1}) async {
    // 使用漫画大全列表 (按人气排序)，支持分页
    final suffix = page > 1 ? '_p$page' : '';
    final html = await _get('/list/view$suffix.html');
    return _parseComicCards(html);
  }

  // ---------------------------------------------------------------------------
  // 最新更新
  // ---------------------------------------------------------------------------
  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    // 最新更新列表，支持分页
    final suffix = page > 1 ? '_p$page' : '';
    final html = await _get('/list/update$suffix.html');
    return _parseComicCards(html);
  }

  // ---------------------------------------------------------------------------
  // 搜索
  // ---------------------------------------------------------------------------
  @override
  Future<List<Manga>> search(String query, {int page = 1}) async {
    final encoded = Uri.encodeComponent(query);
    final suffix = page > 1 ? '_p$page' : '';
    final html = await _get('/s/$encoded$suffix.html');
    return _parseSearchList(html);
  }

  // ---------------------------------------------------------------------------
  // 漫画详情 + 章节列表
  // ---------------------------------------------------------------------------
  @override
  Future<MangaDetail> getMangaDetail(String mangaId) async {
    final html = await _get('/comic/$mangaId/');
    return _parseMangaDetail(mangaId, html);
  }

  // ---------------------------------------------------------------------------
  // 章节图片列表
  // ---------------------------------------------------------------------------
  @override
  Future<List<String>> getChapterPages(String chapterId) async {
    // chapterId 格式: "mangaId/chapterId"
    final parts = chapterId.split('/');
    if (parts.length < 2) {
      throw ArgumentError('无效的 chapterId 格式: $chapterId');
    }
    final mangaId = parts[0];
    final chapId = parts[1];

    final html = await _get('/comic/$mangaId/$chapId.html');
    return _parseChapterPages(html);
  }

  // ===========================================================================
  // 解析方法
  // ===========================================================================

  /// 通用漫画卡片解析 (列表页/更新页/首页共用)
  List<Manga> _parseComicCards(String html) {
    final doc = html_parser.parse(html);
    final mangas = <Manga>[];

    final items = doc.querySelectorAll('li');
    for (final item in items) {
      final linkEl = item.querySelector('a[href*="/comic/"]');
      if (linkEl == null) continue;

      final href = linkEl.attributes['href'] ?? '';
      final id = _extractMangaId(href);
      if (id.isEmpty) continue;

      final imgEl = item.querySelector('img');
      final title = imgEl?.attributes['alt'] ??
          item.querySelector('p a')?.text.trim() ??
          '';
      if (title.isEmpty) continue;

      final coverSrc =
          imgEl?.attributes['src'] ?? imgEl?.attributes['data-src'] ?? '';
      final coverUrl = _normalizeCoverUrl(coverSrc);

      // 避免重复
      if (mangas.any((m) => m.id == id)) continue;

      mangas.add(Manga(
        id: id,
        title: title,
        coverUrl: coverUrl,
        sourceId: identifier,
      ));
    }
    return mangas;
  }

  /// 解析搜索结果页
  List<Manga> _parseSearchList(String html) {
    final doc = html_parser.parse(html);
    final mangas = <Manga>[];

    // 搜索结果 div.book-result > ul > li
    final items = doc.querySelectorAll('.book-result li, .cf li');
    for (final item in items) {
      final linkEl = item.querySelector('a[href*="/comic/"]');
      if (linkEl == null) continue;

      final href = linkEl.attributes['href'] ?? '';
      final id = _extractMangaId(href);
      if (id.isEmpty) continue;

      final imgEl = item.querySelector('img');
      final title = imgEl?.attributes['alt'] ??
          item.querySelector('dt a, .book-title a')?.text.trim() ??
          '';
      if (title.isEmpty) continue;

      final coverSrc =
          imgEl?.attributes['src'] ?? imgEl?.attributes['data-src'] ?? '';
      final coverUrl = _normalizeCoverUrl(coverSrc);

      final authorEl = item.querySelectorAll('dd').where(
            (dd) => dd.querySelector('strong')?.text.contains('作者') ?? false,
          );
      String author = '';
      if (authorEl.isNotEmpty) {
        author = authorEl.first.querySelector('a')?.text.trim() ?? '';
      }

      final descEl = item.querySelectorAll('dd').where(
            (dd) => dd.querySelector('strong')?.text.contains('簡介') ?? false,
          );
      String desc = '';
      if (descEl.isNotEmpty) {
        desc = descEl.first.text.replaceFirst(RegExp(r'^簡介：\s*'), '').trim();
      }

      mangas.add(Manga(
        id: id,
        title: title,
        coverUrl: coverUrl,
        author: author,
        description: desc,
        sourceId: identifier,
      ));
    }
    return mangas;
  }

  /// 解析漫画详情页
  MangaDetail _parseMangaDetail(String mangaId, String html) {
    final doc = html_parser.parse(html);

    // 标题
    final title = doc.querySelector('h1')?.text.trim() ?? '';

    // 封面
    final coverEl = doc.querySelector('.book-cover img, .hcover img');
    final coverSrc =
        coverEl?.attributes['src'] ?? coverEl?.attributes['data-src'] ?? '';
    final coverUrl = _normalizeCoverUrl(coverSrc);

    // 作者
    String author = '';
    final detailItems = doc.querySelectorAll('li, .detail-list li');
    for (final li in detailItems) {
      final strong = li.querySelector('strong');
      if (strong != null && strong.text.contains('作者')) {
        author = li.querySelector('a')?.text.trim() ?? '';
        break;
      }
    }

    // 描述
    final descEl = doc.querySelector('#intro-all, #intro-cut, .book-intro');
    final desc = descEl?.text.trim() ?? '';

    // 标签
    final tags = <String>[];
    for (final li in detailItems) {
      final strong = li.querySelector('strong');
      if (strong != null &&
          (strong.text.contains('劇情') || strong.text.contains('類型'))) {
        tags.addAll(li
            .querySelectorAll('a')
            .map((a) => a.text.trim())
            .where((t) => t.isNotEmpty));
        break;
      }
    }

    // 状态
    String status = '';
    for (final li in detailItems) {
      final strong = li.querySelector('strong');
      if (strong != null && strong.text.contains('狀態')) {
        status = li.text.replaceFirst(strong.text, '').trim();
        if (status.contains('連載')) {
          status = '連載中';
        } else if (status.contains('完結')) {
          status = '已完結';
        }
        break;
      }
    }

    // 章节列表
    final chapters = <Chapter>[];
    int chapterIndex = 0;

    // 章节分组: h4 后面的 div 里面的 ul > li > a
    final chapterSections = doc.querySelectorAll('.chapter-list');
    if (chapterSections.isEmpty) {
      // 回退尝试: 直接查找章节链接
      final chapterLinks =
          doc.querySelectorAll('a[href*="/comic/$mangaId/"][href\$=".html"]');
      for (final a in chapterLinks) {
        final chHref = a.attributes['href'] ?? '';
        final chIdMatch = RegExp(r'/comic/\d+/(\d+)\.html').firstMatch(chHref);
        if (chIdMatch == null) continue;

        final chapId = chIdMatch.group(1)!;
        final chTitle = a.text.trim();
        if (chTitle.isEmpty) continue;

        chapters.add(Chapter(
          id: '$mangaId/$chapId',
          title: chTitle,
          index: chapterIndex++,
          mangaId: mangaId,
          sourceId: identifier,
        ));
      }
    } else {
      // 按 DOM 顺序遍历所有章节分组（不同类型：单话、单行本、番外等）
      for (final section in chapterSections) {
        // 每个 section 内有多个 ul（分页组），ul 间按章节范围升序排列，
        // 但每个 ul 内部的 li 是降序排列的。
        // 正确做法：按 DOM 顺序遍历 ul，每个 ul 内部反转后拼接。
        final uls = section.children.where((e) => e.localName == 'ul').toList();
        for (final ul in uls) {
          // 获取 ul 的直接子 li 元素（package:html 不支持 :scope）
          final lis = ul.children.where((e) => e.localName == 'li').toList();
          // 反转每个 ul 内部的 li，使其变为升序
          for (final li in lis.reversed) {
            final a = li.querySelector('a[href\$=".html"]');
            if (a == null) continue;

            final chHref = a.attributes['href'] ?? '';
            final chIdMatch =
                RegExp(r'/comic/\d+/(\d+)\.html').firstMatch(chHref);
            if (chIdMatch == null) continue;

            final chapId = chIdMatch.group(1)!;
            final chTitle = a.attributes['title'] ??
                a.querySelector('span')?.text.trim() ??
                a.text.trim();
            if (chTitle.isEmpty) continue;

            // 去重
            if (chapters.any((c) => c.id == '$mangaId/$chapId')) continue;

            chapters.add(Chapter(
              id: '$mangaId/$chapId',
              title: chTitle,
              index: chapterIndex++,
              mangaId: mangaId,
              sourceId: identifier,
            ));
          }
        }
      }
    }

    return MangaDetail(
      manga: Manga(
        id: mangaId,
        title: title,
        coverUrl: coverUrl,
        author: author,
        description: desc,
        sourceId: identifier,
        tags: tags,
        status: status,
      ),
      chapters: chapters,
    );
  }

  /// 解析章节图片列表 (核心: 解密 packed JS)
  List<String> _parseChapterPages(String html) {
    // 提取 packed JS 脚本
    final scriptRegex = RegExp(
      r"""window\[.*?\]\(function\(p,a,c,k,e,d\)\{.*?\}\('(.*?)',(\d+),(\d+),'(.*?)'\[.*?\]\('(.*?)'\),(\d+),\{?\}?\)\)""",
      dotAll: true,
    );

    var match = scriptRegex.firstMatch(html);
    if (match == null) {
      // 备用正则
      final altRegex = RegExp(
        r"""function\(p,a,c,k,e,d\)\{.*?\}\('(.*?)',(\d+),(\d+),'(.*?)'\.""",
        dotAll: true,
      );
      match = altRegex.firstMatch(html);
    }

    if (match == null) {
      throw Exception('无法找到 packed JS 数据');
    }

    final p = match.group(1)!; // 模板字符串
    final a = int.parse(match.group(2)!); // 进制 (通常 62)
    final c = int.parse(match.group(3)!); // 字典大小
    final encodedDict = match.group(4)!; // LZString 编码的字典

    // 解压 LZString 获取字典
    final decompressed = LZString.decompressFromBase64(encodedDict);
    if (decompressed == null || decompressed.isEmpty) {
      throw Exception('LZString 解压失败');
    }

    final dictWords = decompressed.split('|');

    // 运行 unpacker
    final decoded = _unpack(p, a, c, dictWords);

    // 从解码结果中提取 JSON
    final jsonRegex = RegExp(r'SMH\.imgData\(({.*?})\)\.preInit\(\)');
    final jsonMatch = jsonRegex.firstMatch(decoded);
    if (jsonMatch == null) {
      throw Exception('无法从解码数据中提取图片信息');
    }

    final jsonStr = jsonMatch.group(1)!;
    final Map<String, dynamic> imgData = json.decode(jsonStr);

    final path = imgData['path'] as String; // 图片路径前缀
    final files = (imgData['files'] as List).cast<String>();
    final sl = imgData['sl'] as Map<String, dynamic>?;

    String query = '';
    if (sl != null) {
      query = '?e=${sl['e']}&m=${sl['m']}';
    }

    return files.map((file) {
      final decodedFile = Uri.decodeComponent(file);
      final encodedPath = Uri.encodeFull('$path$decodedFile');
      return '$_imgCdnHost$encodedPath$query';
    }).toList();
  }

  // ===========================================================================
  // Dean Edwards Packer 解码
  // ===========================================================================

  /// Dean Edwards' JavaScript unpacker
  String _unpack(String p, int a, int c, List<String> k) {
    // 构建字典: 将编码的 key 映射到字典中的值
    final dict = <String, String>{};
    while (c-- > 0) {
      final key = _encodeBase(c, a);
      dict[key] = (c < k.length && k[c].isNotEmpty) ? k[c] : key;
    }

    // 用字典替换模板中的编码单词
    return p.replaceAllMapped(RegExp(r'\b\w+\b'), (m) {
      final word = m.group(0)!;
      return dict[word] ?? word;
    });
  }

  /// 将数字编码为指定进制的字符串 (支持最多62进制)
  String _encodeBase(int c, int a) {
    final remainder = c % a;
    final prefix = c < a ? '' : _encodeBase(c ~/ a, a);
    final char = remainder > 35
        ? String.fromCharCode(remainder + 29) // a-z 对应 36-61
        : remainder.toRadixString(36); // 0-9, a-z
    return '$prefix$char';
  }

  // ===========================================================================
  // 工具方法
  // ===========================================================================

  /// 从 href 中提取漫画 ID (数字)
  String _extractMangaId(String href) {
    final match = RegExp(r'/comic/(\d+)/?').firstMatch(href);
    return match?.group(1) ?? '';
  }

  /// 规范化封面 URL
  String _normalizeCoverUrl(String src) {
    if (src.isEmpty) return '';
    if (src.startsWith('//')) return 'https:$src';
    if (src.startsWith('/')) return '$baseUrl$src';
    return src;
  }
}
