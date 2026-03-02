import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/chapter.dart';
import '../../providers/manga_provider.dart';
import '../../providers/reader_provider.dart';
import '../../providers/source_provider.dart';

class ReaderPage extends ConsumerStatefulWidget {
  final String sourceId;
  final String chapterId;
  final String mangaId;
  final String mangaTitle;
  final String chapterTitle;
  final String coverUrl;
  final List<Chapter> chapters;
  final int currentIndex;

  const ReaderPage({
    super.key,
    required this.sourceId,
    required this.chapterId,
    required this.mangaId,
    required this.mangaTitle,
    required this.chapterTitle,
    required this.coverUrl,
    required this.chapters,
    required this.currentIndex,
  });

  @override
  ConsumerState<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends ConsumerState<ReaderPage>
    with SingleTickerProviderStateMixin {
  bool _showOverlay = false;
  late int _currentChapterIndex;
  late String _currentChapterId;
  late String _currentChapterTitle;
  int _currentPageIndex = 0;

  // 浣跨敤 UniqueKey 寮哄埗閲嶅缓闃呰鍣ㄥ瓙鏍戯紝鏇夸唬鎵嬪姩 dispose/recreate 鎺у埗鍣ㄧ殑 hack
  int _horizontalJumpRequestId = 0;
  int _horizontalJumpPageIndex = 0;

  // 缂撳瓨 image headers锛岄伩鍏嶆瘡寮犲浘鐗囬兘閲嶆柊鏌ユ壘 adapter
  late Map<String, String> _imageHeaders;

  late final AnimationController _overlayAnimController;
  late final Animation<double> _overlayAnim;

  @override
  void initState() {
    super.initState();
    _currentChapterIndex = widget.currentIndex;
    _currentChapterId = widget.chapterId;
    _currentChapterTitle = widget.chapterTitle;

    _imageHeaders = _resolveImageHeaders();

    _overlayAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _overlayAnim = CurvedAnimation(
      parent: _overlayAnimController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _overlayAnimController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Map<String, String> _resolveImageHeaders() {
    final adapter =
        ref.read(adapterRegistryProvider).requireAdapter(widget.sourceId);
    return adapter.imageHeaders;
  }

  void _toggleOverlay() {
    setState(() => _showOverlay = !_showOverlay);
    if (_showOverlay) {
      _overlayAnimController.forward();
    } else {
      _overlayAnimController.reverse();
    }
  }

  void _setOverlayVisible(bool visible) {
    if (_showOverlay == visible) return;
    _toggleOverlay();
  }

  void _saveProgress(int pageIndex) {
    if (pageIndex == _currentPageIndex) return;
    _currentPageIndex = pageIndex;
    ref.read(readingHistoryProvider.notifier).saveProgress(
          mangaId: widget.mangaId,
          sourceId: widget.sourceId,
          mangaTitle: widget.mangaTitle,
          coverUrl: widget.coverUrl,
          chapterId: _currentChapterId,
          chapterTitle: _currentChapterTitle,
          pageIndex: pageIndex,
        );
  }

  void _switchChapter(int newIndex) {
    if (newIndex < 0 || newIndex >= widget.chapters.length) return;

    final chapter = widget.chapters[newIndex];
    setState(() {
      _currentChapterIndex = newIndex;
      _currentChapterId = chapter.id;
      _currentChapterTitle = chapter.title;
      _currentPageIndex = 0;
      // 閫氳繃鏇存崲 key 寮哄埗 Flutter 閲嶅缓鏁翠釜闃呰鍣ㄥ瓙鏍戯紝
      // 鏂扮殑鎺у埗鍣ㄧ敱瀛愮粍浠惰嚜宸卞垱寤猴紝褰诲簳娑堥櫎鎵嬪姩 dispose/recreate 鐨?hack
      _horizontalJumpPageIndex = 0;
      _horizontalJumpRequestId++;
    });
  }

  bool get _hasPrevChapter => _currentChapterIndex > 0;
  bool get _hasNextChapter => _currentChapterIndex < widget.chapters.length - 1;

  ChapterPagesQuery get _currentQuery => ChapterPagesQuery(
        sourceId: widget.sourceId,
        chapterId: _currentChapterId,
      );

  @override
  Widget build(BuildContext context) {
    final readerMode = ref.watch(readerModeProvider);
    final pagesAsync = ref.watch(chapterPagesProvider(_currentQuery));

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 闃呰鍣ㄥ唴瀹?          KeyedSubtree(
            key: ValueKey(_currentChapterId),
            child: pagesAsync.when(
              data: (pages) {
                if (pages.isEmpty) {
                  return const Center(
                    child:
                        Text('鏆傛棤椤甸潰', style: TextStyle(color: Colors.white54)),
                  );
                }
                return readerMode == ReaderMode.vertical
                    ? _VerticalReader(
                        chapterId: _currentChapterId,
                        pages: pages,
                        headers: _imageHeaders,
                        hasNextChapter: _hasNextChapter,
                        nextChapterTitle: _hasNextChapter
                            ? widget.chapters[_currentChapterIndex + 1].title
                            : null,
                        onPageChanged: _saveProgress,
                        onReachEnd: () =>
                            _switchChapter(_currentChapterIndex + 1),
                        onTapCenter: _toggleOverlay,
                      )
                    : _HorizontalReader(
                        chapterId: _currentChapterId,
                        pages: pages,
                        headers: _imageHeaders,
                        initialPageIndex: _currentPageIndex,
                        jumpRequestId: _horizontalJumpRequestId,
                        jumpToPageIndex: _horizontalJumpPageIndex,
                        hasNextChapter: _hasNextChapter,
                        nextChapterTitle: _hasNextChapter
                            ? widget.chapters[_currentChapterIndex + 1].title
                            : null,
                        onPageChanged: _saveProgress,
                        onReachEnd: () =>
                            _switchChapter(_currentChapterIndex + 1),
                        onTapCenter: _toggleOverlay,
                      );
              },
              loading: () => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white.withOpacity(0.4),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _currentChapterTitle,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.3),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              error: (e, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.wifi_off_rounded,
                        size: 48, color: Colors.white.withOpacity(0.15)),
                    const SizedBox(height: 16),
                    Text('鍔犺浇澶辫触',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 15,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Text('$e',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.25),
                            fontSize: 12),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    _ActionChip(
                      label: '閲嶈瘯',
                      icon: Icons.refresh_rounded,
                      onTap: () =>
                          ref.invalidate(chapterPagesProvider(_currentQuery)),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 娴姩椤电爜鎸囩ず鍣?          if (!_showOverlay &&
              pagesAsync.valueOrNull != null &&
              pagesAsync.valueOrNull!.isNotEmpty)
            _buildFloatingIndicator(pagesAsync.valueOrNull!.length),

          // 椤堕儴瑕嗙洊灞?          _buildTopOverlay(context),

          // 搴曢儴瑕嗙洊灞?          _buildBottomOverlay(
            context,
            pagesAsync.valueOrNull?.length ?? 0,
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingIndicator(int totalPages) {
    final current = (_currentPageIndex + 1).clamp(1, totalPages);
    return Positioned(
      bottom: MediaQuery.of(context).padding.bottom + 8,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$current / $totalPages',
            style: TextStyle(
              color: Colors.white.withOpacity(0.45),
              fontSize: 11,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopOverlay(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedBuilder(
        animation: _overlayAnim,
        builder: (context, child) {
          if (_overlayAnim.value == 0 && !_showOverlay) {
            return const SizedBox.shrink();
          }
          return Transform.translate(
            offset: Offset(0, -60 * (1 - _overlayAnim.value)),
            child: Opacity(
              opacity: _overlayAnim.value,
              child: child,
            ),
          );
        },
        child: Container(
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 8,
            bottom: 12,
            left: 8,
            right: 16,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.85),
                Colors.black.withOpacity(0.6),
                Colors.transparent,
              ],
              stops: const [0.0, 0.7, 1.0],
            ),
          ),
          child: Row(
            children: [
              _OverlayIconBtn(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.mangaTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _currentChapterTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.45),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomOverlay(BuildContext context, int totalPages) {
    final readerMode = ref.watch(readerModeProvider);

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: AnimatedBuilder(
        animation: _overlayAnim,
        builder: (context, child) {
          if (_overlayAnim.value == 0 && !_showOverlay) {
            return const SizedBox.shrink();
          }
          return Transform.translate(
            offset: Offset(0, 60 * (1 - _overlayAnim.value)),
            child: Opacity(
              opacity: _overlayAnim.value,
              child: child,
            ),
          );
        },
        child: Container(
          padding: EdgeInsets.only(
            top: 20,
            bottom: MediaQuery.of(context).padding.bottom + 16,
            left: 20,
            right: 20,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withOpacity(0.85),
                Colors.black.withOpacity(0.6),
                Colors.transparent,
              ],
              stops: const [0.0, 0.7, 1.0],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 杩涘害婊戝潡
              if (totalPages > 1 && readerMode == ReaderMode.horizontal)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 36,
                        child: Text(
                          '${_currentPageIndex + 1}',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderThemeData(
                            trackHeight: 2,
                            thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 6),
                            overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 14),
                            activeTrackColor: Colors.white.withOpacity(0.6),
                            inactiveTrackColor: Colors.white.withOpacity(0.1),
                            thumbColor: Colors.white,
                            overlayColor: Colors.white.withOpacity(0.08),
                          ),
                          child: Slider(
                            value: _currentPageIndex
                                .toDouble()
                                .clamp(0, (totalPages - 1).toDouble()),
                            min: 0,
                            max: (totalPages - 1).toDouble(),
                            onChanged: (v) {
                              final idx = v.round();
                              setState(() {
                                _currentPageIndex = idx;
                                _horizontalJumpPageIndex = idx;
                                _horizontalJumpRequestId++;
                              });
                            },
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 36,
                        child: Text(
                          '$totalPages',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // 鎺у埗鎸夐挳琛?              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _OverlayAction(
                    icon: Icons.skip_previous_rounded,
                    label: '涓婁竴绔?,
                    enabled: _hasPrevChapter,
                    onTap: _hasPrevChapter
                        ? () {
                            _setOverlayVisible(false);
                            _switchChapter(_currentChapterIndex - 1);
                          }
                        : null,
                  ),
                  _OverlayAction(
                    icon: readerMode == ReaderMode.vertical
                        ? Icons.view_day_rounded
                        : Icons.view_carousel_rounded,
                    label: readerMode == ReaderMode.vertical ? '鏉℃极妯″紡' : '缈婚〉妯″紡',
                    enabled: true,
                    onTap: () {
                      ref.read(readerModeProvider.notifier).toggle();
                    },
                  ),
                  _OverlayAction(
                    icon: Icons.skip_next_rounded,
                    label: '涓嬩竴绔?,
                    enabled: _hasNextChapter,
                    onTap: _hasNextChapter
                        ? () {
                            _setOverlayVisible(false);
                            _switchChapter(_currentChapterIndex + 1);
                          }
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 鈹€鈹€鈹€ 鍨傜洿闃呰鍣?鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€
class _VerticalReader extends StatefulWidget {
  final String chapterId;
  final List<String> pages;
  final Map<String, String> headers;
  final bool hasNextChapter;
  final String? nextChapterTitle;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onReachEnd;
  final VoidCallback onTapCenter;

  const _VerticalReader({
    required this.chapterId,
    required this.pages,
    required this.headers,
    required this.hasNextChapter,
    this.nextChapterTitle,
    required this.onPageChanged,
    required this.onReachEnd,
    required this.onTapCenter,
  });

  @override
  State<_VerticalReader> createState() => _VerticalReaderState();
}

class _VerticalReaderState extends State<_VerticalReader> {
  final ScrollController _controller = ScrollController();
  bool _switchTriggered = false;

  @override
  void didUpdateWidget(covariant _VerticalReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chapterId != widget.chapterId) {
      _switchTriggered = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_controller.hasClients) {
          _controller.jumpTo(0);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleScroll(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      final pos = _controller.position;
      if (pos.maxScrollExtent > 0) {
        final progress = pos.pixels / pos.maxScrollExtent;
        final index = (progress * (widget.pages.length - 1)).round();
        if (index >= 0 && index < widget.pages.length) {
          widget.onPageChanged(index);
        }
      }
    }
    if (notification is ScrollEndNotification && !_switchTriggered) {
      final pos = _controller.position;
      if (pos.pixels >= pos.maxScrollExtent - 2 && widget.hasNextChapter) {
        _switchTriggered = true;
        widget.onReachEnd();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        _handleScroll(notification);
        return false;
      },
      child: GestureDetector(
        onTap: widget.onTapCenter,
        child: ListView.builder(
          controller: _controller,
          physics: const BouncingScrollPhysics(),
          itemCount: widget.pages.length + (widget.hasNextChapter ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == widget.pages.length) {
              return _NextChapterHint(title: widget.nextChapterTitle ?? '');
            }
            return _PageImage(
              url: widget.pages[index],
              headers: widget.headers,
              fitWidth: true,
            );
          },
        ),
      ),
    );
  }
}

// 鈹€鈹€鈹€ 姘村钩闃呰鍣?鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€
class _HorizontalReader extends StatefulWidget {
  final String chapterId;
  final List<String> pages;
  final Map<String, String> headers;
  final int initialPageIndex;
  final int jumpRequestId;
  final int jumpToPageIndex;
  final bool hasNextChapter;
  final String? nextChapterTitle;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onReachEnd;
  final VoidCallback onTapCenter;

  const _HorizontalReader({
    required this.chapterId,
    required this.pages,
    required this.headers,
    required this.initialPageIndex,
    required this.jumpRequestId,
    required this.jumpToPageIndex,
    required this.hasNextChapter,
    this.nextChapterTitle,
    required this.onPageChanged,
    required this.onReachEnd,
    required this.onTapCenter,
  });

  @override
  State<_HorizontalReader> createState() => _HorizontalReaderState();
}

class _HorizontalReaderState extends State<_HorizontalReader> {
  late final PageController _controller = PageController(
    initialPage: widget.initialPageIndex.clamp(0, widget.pages.length - 1),
  );
  late int _lastJumpRequestId = widget.jumpRequestId;
  bool _switchTriggered = false;

  @override
  void didUpdateWidget(covariant _HorizontalReader oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.chapterId != widget.chapterId) {
      _switchTriggered = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_controller.hasClients) {
          _controller.jumpToPage(0);
        }
      });
      return;
    }

    if (widget.jumpRequestId != _lastJumpRequestId) {
      _lastJumpRequestId = widget.jumpRequestId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_controller.hasClients) return;
        final max = widget.pages.length - 1;
        if (max < 0) return;
        final target = widget.jumpToPageIndex.clamp(0, max);
        _controller.jumpToPage(target);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTapCenter,
      child: PageView.builder(
        controller: _controller,
        itemCount: widget.pages.length + (widget.hasNextChapter ? 1 : 0),
        onPageChanged: (index) {
          if (index < widget.pages.length) {
            widget.onPageChanged(index);
          } else if (index == widget.pages.length &&
              widget.hasNextChapter &&
              !_switchTriggered) {
            _switchTriggered = true;
            widget.onReachEnd();
          }
        },
        itemBuilder: (context, index) {
          if (index == widget.pages.length) {
            return _NextChapterHint(title: widget.nextChapterTitle ?? '');
          }
          return InteractiveViewer(
            minScale: 1.0,
            maxScale: 3.0,
            child: Center(
              child: _PageImage(
                url: widget.pages[index],
                headers: widget.headers,
                fitWidth: false,
              ),
            ),
          );
        },
      ),
    );
  }
}

// 鈹€鈹€鈹€ 椤甸潰鍥剧墖 鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€
class _PageImage extends StatelessWidget {
  final String url;
  final Map<String, String> headers;
  final bool fitWidth;

  const _PageImage({
    required this.url,
    required this.headers,
    required this.fitWidth,
  });

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: url,
      fit: fitWidth ? BoxFit.fitWidth : BoxFit.contain,
      width: fitWidth ? double.infinity : null,
      httpHeaders: headers,
      placeholder: (_, __) => Container(
        height: fitWidth ? 500 : null,
        color: Colors.black,
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white.withOpacity(0.15),
            ),
          ),
        ),
      ),
      errorWidget: (_, __, ___) => Container(
        height: fitWidth ? 300 : null,
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.broken_image_outlined,
                  color: Colors.white.withOpacity(0.12), size: 40),
              const SizedBox(height: 6),
              Text(
                '鍔犺浇澶辫触',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.2), fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 鈹€鈹€鈹€ 涓嬩竴绔犳彁绀?鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€
class _NextChapterHint extends StatelessWidget {
  final String title;

  const _NextChapterHint({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white.withOpacity(0.3),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '鍗冲皢杩涘叆涓嬩竴绔?,
              style: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                color: Colors.white.withOpacity(0.25),
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// 鈹€鈹€鈹€ 瑕嗙洊灞傚浘鏍囨寜閽?鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€
class _OverlayIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _OverlayIconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

// 鈹€鈹€鈹€ 瑕嗙洊灞傛搷浣滄寜閽?鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€
class _OverlayAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback? onTap;

  const _OverlayAction({
    required this.icon,
    required this.label,
    required this.enabled,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1.0 : 0.25,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.55),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 鈹€鈹€鈹€ 閿欒鐘舵€佹搷浣滄寜閽?鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€
class _ActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white.withOpacity(0.5), size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
