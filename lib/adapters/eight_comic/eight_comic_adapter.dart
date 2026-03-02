import 'package:html/parser.dart' as html_parser;

import '../../core/network/http_client.dart';
import '../../models/manga.dart';
import '../../models/manga_detail.dart';
import '../../models/chapter.dart';
import '../base_adapter.dart';

/// 無限動漫 (8comic.com) 適配器
///
/// 圖片 URL 生成算法:
/// 閱讀頁面包含一個名為 `s_r0fdn6` 的長字串，每 47 個字元為一個章節塊:
///   [0:2]   -> lc() 解碼後得到該章節總頁數
///   [2:42]  -> 40 個字元的後綴資料
///   [42:44] -> lc() 解碼後得到 imgId + catId (如 "72" -> img7, cat2)
///   [44:46] -> lc() 解碼後得到章節編號
///   [46:47] -> 分部標識
///
/// 每頁的圖片 URL:
///   offset = (floor((page-1)/10)%10) + ((page-1)%10)*3
///   suffix = suffixData.substring(offset, offset+3)
///   url = https://img{imgId}.8comic.com/{catId}/{mangaId}/{ch}/{nn(page)}_{suffix}.jpg
class EightComicAdapter extends MangaAdapter {
  final _http = HttpClient();

  @override
  String get name => '無限動漫';

  @override
  String get identifier => 'eight_comic';

  @override
  String get baseUrl => 'https://www.8comic.com';

  @override
  String get iconUrl => '';

  @override
  String get language => 'zh-tw';

  @override
  bool get supportsLatest => true;

  /// 閱讀器頁面基址 (用於獲取圖片資料)
  static const _readerBaseUrl = 'https://www.comicabc.com';

  @override
  Map<String, String> get headers => {
        'Referer': baseUrl,
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
      };

  @override
  Map<String, String> get imageHeaders => {
        'Referer': '$_readerBaseUrl/',
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
      };

  @override
  List<MangaSortType> get supportedSortTypes => [
        MangaSortType.popular,
        MangaSortType.latest,
        MangaSortType.newest,
      ];

  @override
  Future<List<Manga>> getList(MangaSortType sortType, {int page = 1}) async {
    final key = switch (sortType) {
      MangaSortType.popular => 'h',
      MangaSortType.latest => 'u',
      MangaSortType.newest => 'n',
      MangaSortType.rating => 'h',
    };
    final html = await _get('/comic/$key-$page.html');
    return _parseMangaList(html);
  }

  // ---------------------------------------------------------------------------
  // 熱門連載
  // ---------------------------------------------------------------------------
  @override
  Future<List<Manga>> getPopular({int page = 1}) async {
    final html = await _get('/comic/h-$page.html');
    return _parseMangaList(html);
  }

  // ---------------------------------------------------------------------------
  // 最新更新
  // ---------------------------------------------------------------------------
  @override
  Future<List<Manga>> getLatest({int page = 1}) async {
    final html = await _get('/comic/u-$page.html');
    return _parseMangaList(html);
  }

  // ---------------------------------------------------------------------------
  // 搜索
  // ---------------------------------------------------------------------------
  @override
  Future<List<Manga>> search(String query, {int page = 1}) async {
    final html = await _get('/search/', queryParameters: {'key': query});
    return _parseSearchResults(html);
  }

  // ---------------------------------------------------------------------------
  // 漫畫詳情 + 章節列表
  // ---------------------------------------------------------------------------
  @override
  Future<MangaDetail> getMangaDetail(String mangaId) async {
    final html = await _get('/html/$mangaId.html');
    return _parseMangaDetail(mangaId, html);
  }

  // ---------------------------------------------------------------------------
  // 章節圖片列表 (核心: 解碼 s_r0fdn6 字串)
  // ---------------------------------------------------------------------------
  @override
  Future<List<String>> getChapterPages(String chapterId) async {
    // chapterId 格式: "mangaId:chapterNo"
    final parts = chapterId.split(':');
    if (parts.length < 2) {
      throw ArgumentError('無效的 chapterId 格式: $chapterId');
    }
    final mangaId = parts[0];
    final chapterNo = parts[1];

    final html = await _getReader(mangaId, chapterNo);
    return _parseChapterPages(mangaId, chapterNo, html);
  }

  // ===========================================================================
  // HTTP 請求
  // ===========================================================================

  Future<String> _get(String path,
      {Map<String, dynamic>? queryParameters}) async {
    final response = await _http.get(
      '$baseUrl$path',
      headers: headers,
      queryParameters: queryParameters,
    );
    return response.data as String;
  }

  Future<String> _getReader(String mangaId, String chapterNo) async {
    final response = await _http.get(
      '$_readerBaseUrl/online/new-$mangaId.html?ch=$chapterNo',
      headers: {
        ...headers,
        'Referer': '$baseUrl/',
      },
    );
    return response.data as String;
  }

  // ===========================================================================
  // 解析方法
  // ===========================================================================

  /// 解析漫畫列表頁 (熱門/最新/新作)
  List<Manga> _parseMangaList(String html) {
    final doc = html_parser.parse(html);
    final mangas = <Manga>[];
    final seen = <String>{};

    // 漫畫卡片使用 a.comicpic_col6 類名，避免匹配導航分類鏈接
    final links = doc.querySelectorAll('a.comicpic_col6');
    for (final link in links) {
      final href = link.attributes['href'] ?? '';
      final id = _extractMangaId(href);
      if (id.isEmpty || seen.contains(id)) continue;

      // 標題: 優先從 a[title] 屬性取，其次從 li.comicpic_col6_name 取，再從 img[alt] 取
      final title = link.attributes['title']?.trim() ??
          link.querySelector('.comicpic_col6_name')?.text.trim() ??
          link.querySelector('img')?.attributes['alt']?.trim() ??
          '';
      if (title.isEmpty) continue;

      // 封面圖片: li.li-covers > img
      final imgEl = link.querySelector('img');
      final coverSrc =
          imgEl?.attributes['src'] ?? imgEl?.attributes['data-src'] ?? '';
      final coverUrl = _normalizeCoverUrl(coverSrc);

      seen.add(id);
      mangas.add(Manga(
        id: id,
        title: title,
        coverUrl: coverUrl,
        sourceId: identifier,
      ));
    }
    return mangas;
  }

  /// 解析搜索結果頁
  List<Manga> _parseSearchResults(String html) {
    final doc = html_parser.parse(html);
    final mangas = <Manga>[];
    final seen = <String>{};

    // 搜索結果也使用 a.comicpic_col6 類名
    var links = doc.querySelectorAll('a.comicpic_col6');
    // 若搜索結果無 comicpic_col6 類，退回到 a[href] 匹配（僅匹配 /html/數字.html 格式）
    if (links.isEmpty) {
      links = doc.querySelectorAll('a[href]');
    }
    for (final link in links) {
      final href = link.attributes['href'] ?? '';
      final id = _extractMangaId(href);
      if (id.isEmpty || seen.contains(id)) continue;

      final title = link.attributes['title']?.trim() ??
          link.querySelector('.comicpic_col6_name')?.text.trim() ??
          link.querySelector('img')?.attributes['alt']?.trim() ??
          link.text.trim();
      if (title.isEmpty) continue;

      final imgEl = link.querySelector('img');
      final coverSrc =
          imgEl?.attributes['src'] ?? imgEl?.attributes['data-src'] ?? '';
      final coverUrl = _normalizeCoverUrl(coverSrc);

      seen.add(id);
      mangas.add(Manga(
        id: id,
        title: title,
        coverUrl: coverUrl,
        sourceId: identifier,
      ));
    }
    return mangas;
  }

  /// 解析漫畫詳情頁
  MangaDetail _parseMangaDetail(String mangaId, String html) {
    final doc = html_parser.parse(html);

    // 標題: 8comic 使用 <li class="h2 mb-1">標題</li> 而非 h1/h3
    final title = doc.querySelector('li.h2')?.text.trim() ??
        doc.querySelector('h3')?.text.trim() ??
        doc.querySelector('h1')?.text.trim() ??
        '';

    // 封面: img[src*="pics/"]，排除二維碼圖片
    String coverUrl = '';
    final coverEls = doc.querySelectorAll('img[src*="pics/"]');
    for (final el in coverEls) {
      final src = el.attributes['src'] ?? '';
      // 排除 QR code 圖片 (/pics/qr/)
      if (src.contains('/qr/')) continue;
      coverUrl = _normalizeCoverUrl(src);
      break;
    }

    // 作者: 從 span.item-info-author 元素提取
    String author = '';
    final authorEl = doc.querySelector('.item-info-author');
    if (authorEl != null) {
      author = authorEl.text.trim().replaceFirst(RegExp(r'^作者[：:]\s*'), '');
    } else {
      // 退回到正則搜索
      final bodyText = doc.body?.text ?? '';
      final authorMatch =
          RegExp(r'作者[：:]\s*(.+?)(?:[\s\n]|$)').firstMatch(bodyText);
      if (authorMatch != null) {
        author = authorMatch.group(1)?.trim() ?? '';
      }
    }

    // 簡介描述
    String description = '';
    final descEl = doc.querySelector('.item_info_detail');
    if (descEl != null) {
      description = descEl.text.trim();
    }

    // 狀態: 從 item-info-line2 區域提取
    String status = '';
    final infoText =
        doc.querySelector('.item-info-line2')?.text ?? doc.body?.text ?? '';
    if (infoText.contains('已完結') || infoText.contains('完結')) {
      status = '已完結';
    } else if (infoText.contains('連載')) {
      status = '連載中';
    }

    // 類型/標籤: 從面包屑或類別鏈接提取
    final tags = <String>[];
    final categoryLinks = doc.querySelectorAll('a[href*="/comic/"]');
    for (final a in categoryLinks) {
      final text = a.text.trim();
      if (text.isNotEmpty && text.contains('類') && !tags.contains(text)) {
        tags.add(text);
      }
    }

    // 章節列表: a.Ch 元素，通過 onclick 屬性獲取章節資訊
    final chapters = <Chapter>[];
    int chapterIndex = 0;

    final chapterLinks = doc.querySelectorAll('a.Ch');
    for (final a in chapterLinks) {
      final chTitle = a.text.trim();
      if (chTitle.isEmpty) continue;

      // onclick="cview('10660-1.html',1,1);return false;"
      final onclick = a.attributes['onclick'] ?? '';
      final cviewMatch =
          RegExp(r"cview\('(\d+)-(\d+)\.html'").firstMatch(onclick);
      if (cviewMatch == null) continue;

      final chNo = cviewMatch.group(2)!;

      // 去重
      if (chapters.any((c) => c.id == '$mangaId:$chNo')) continue;

      chapters.add(Chapter(
        id: '$mangaId:$chNo',
        title: chTitle,
        index: chapterIndex++,
        mangaId: mangaId,
        sourceId: identifier,
      ));
    }

    return MangaDetail(
      manga: Manga(
        id: mangaId,
        title: title,
        coverUrl: coverUrl,
        author: author,
        description: description,
        sourceId: identifier,
        tags: tags,
        status: status,
      ),
      chapters: chapters,
    );
  }

  /// 解析閱讀頁面，生成圖片 URL 列表
  List<String> _parseChapterPages(
      String mangaId, String chapterNo, String html) {
    // 提取 s_r0fdn6 (或類似變數名) 字串
    final codesMatch = RegExp(
      r"var\s+\w+\s*=\s*'([a-zA-Z0-9]+)'",
    ).allMatches(html);

    String codes = '';
    for (final m in codesMatch) {
      final value = m.group(1) ?? '';
      // s_r0fdn6 字串通常非常長 (每個章節 47 字元)
      if (value.length > 100) {
        codes = value;
        break;
      }
    }

    if (codes.isEmpty) {
      throw Exception('無法從閱讀頁面提取章節資料');
    }

    // 找到目標章節塊 (每塊 47 字元)
    const blockSize = 47;
    final totalBlocks = codes.length ~/ blockSize;
    final chNo = int.tryParse(chapterNo) ?? 1;

    // 搜索匹配的章節塊
    for (int i = 0; i < totalBlocks; i++) {
      final block = codes.substring(i * blockSize, (i + 1) * blockSize);

      // [44:46] 解碼得到章節編號
      final encodedCh = block.substring(44, 46);
      final decodedCh = _lc(encodedCh);

      if (decodedCh == chNo) {
        return _generateImageUrls(mangaId, chapterNo, block);
      }
    }

    throw Exception('找不到章節 $chapterNo 的資料');
  }

  /// 從章節塊生成所有頁面的圖片 URL
  List<String> _generateImageUrls(
      String mangaId, String chapterNo, String block) {
    // [0:2] 解碼得到總頁數
    final totalPages = _lc(block.substring(0, 2));
    // [2:42] 後綴資料
    final suffixData = block.substring(2, 42);
    // [42:44] 解碼得到 imgId + catId
    final catDomDecoded = _lc(block.substring(42, 44)).toString();
    final imgId = catDomDecoded.isNotEmpty ? catDomDecoded[0] : '1';
    final catId = catDomDecoded.length > 1 ? catDomDecoded[1] : '1';

    final urls = <String>[];
    for (int page = 1; page <= totalPages; page++) {
      final offset = _mm(page);
      final suffix = suffixData.substring(offset, offset + 3);
      final pageStr = _nn(page);
      urls.add(
          'https://img$imgId.8comic.com/$catId/$mangaId/$chapterNo/${pageStr}_$suffix.jpg');
    }
    return urls;
  }

  // ===========================================================================
  // 8comic 核心演算法函數
  // ===========================================================================

  /// Base52 解碼: 將 2 字元編碼轉換為數字
  /// az = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
  /// result = az.indexOf(s[0]) * 52 + az.indexOf(s[1])
  int _lc(String s) {
    if (s.length != 2) return int.tryParse(s) ?? 0;
    const az = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final a = az.indexOf(s[0]);
    final b = az.indexOf(s[1]);
    if (a == -1 || b == -1) return 0;
    // 特殊情況: 首字母為 'Z' 表示 8000+
    if (s[0] == 'Z') return 8000 + b;
    return a * 52 + b;
  }

  /// 頁碼偏移計算: 決定從 suffixData 中取後綴的起始位置
  int _mm(int page) {
    return ((page - 1) ~/ 10 % 10) + ((page - 1) % 10) * 3;
  }

  /// 頁碼補零: 1 -> "001", 10 -> "010", 100 -> "100"
  String _nn(int n) {
    if (n < 10) return '00$n';
    if (n < 100) return '0$n';
    return '$n';
  }

  // ===========================================================================
  // 工具方法
  // ===========================================================================

  /// 從 href 中提取漫畫 ID (數字)
  String _extractMangaId(String href) {
    final match = RegExp(r'/html/(\d+)\.html').firstMatch(href);
    return match?.group(1) ?? '';
  }

  /// 規範化封面 URL
  String _normalizeCoverUrl(String src) {
    if (src.isEmpty) return '';
    if (src.startsWith('//')) return 'https:$src';
    if (src.startsWith('/')) return '$baseUrl$src';
    return src;
  }
}
