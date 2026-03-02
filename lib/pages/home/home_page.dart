import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/manga.dart';
import '../../providers/source_provider.dart';
import '../../providers/manga_provider.dart';
import '../shell/shell_page.dart' show isDesktopPlatform;

// ─── 核心枚举 ──────────
enum SortMode { popular, latest }

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {
  SortMode _sortMode = SortMode.popular;
  late ScrollController _scrollController;
  final ValueNotifier<double> _scrollOffset = ValueNotifier(0);
  final ValueNotifier<bool> _isScrollingDown = ValueNotifier(false);
  double _lastOffset = 0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(() {
      _scrollOffset.value = _scrollController.offset;
      if (_scrollController.offset > _lastOffset &&
          _scrollController.offset > 50) {
        if (!_isScrollingDown.value) _isScrollingDown.value = true;
      } else if (_scrollController.offset < _lastOffset ||
          _scrollController.offset <= 0) {
        if (_isScrollingDown.value) _isScrollingDown.value = false;
      }
      _lastOffset = _scrollController.offset;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollOffset.dispose();
    _isScrollingDown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sources = ref.watch(allSourcesProvider);
    final currentSourceId = ref.watch(currentSourceIdProvider);
    final currentSource = sources.firstWhere(
      (s) => s.id == currentSourceId,
      orElse: () => sources.first,
    );

    // 极致深邃/呼吸感的背景
    final bgColor = isDark ? const Color(0xFF030303) : const Color(0xFFFAFAFC);

    return Scaffold(
      backgroundColor: bgColor,
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // ── 底层：带视觉差的流体背景增强（可选，增加几成设计质感）──
          Positioned(
            top: -100,
            right: -100,
            child: Opacity(
              opacity: isDark ? 0.15 : 0.08,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? Colors.blue.shade900 : Colors.blue.shade200,
                  boxShadow: [
                    BoxShadow(
                        color: isDark ? Colors.blue : Colors.blueAccent,
                        blurRadius: 100,
                        spreadRadius: 50)
                  ],
                ),
              ),
            ),
          ),

          // ── 核心内容层 ──
          CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 100, // 给顶部留出悬浮岛空间
                  bottom: isDesktopPlatform
                      ? 24
                      : MediaQuery.of(context).padding.bottom + 24,
                ),
                sliver: _MangaGridSliver(
                  key: ValueKey('${currentSourceId}_${_sortMode.name}'),
                  provider: _sortMode == SortMode.popular
                      ? popularMangaProvider.call
                      : latestMangaProvider.call,
                  sourceId: currentSourceId,
                ),
              ),
            ],
          ),

          // ── 顶层：悬浮控制岛区（Dynamic Island 风格） ──
          _FloatingTopBar(
            sourceName: currentSource.name,
            isDark: isDark,
            sortMode: _sortMode,
            scrollOffset: _scrollOffset,
            isScrollingDown: _isScrollingDown,
            onSortChanged: (mode) {
              HapticFeedback.lightImpact();
              setState(() => _sortMode = mode);
              _scrollController.animateTo(0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutQuart);
            },
            onSourceTap: () =>
                _showSourcePicker(context, sources, currentSourceId),
            onSearchTap: () {
              HapticFeedback.lightImpact();
              context.push('/search');
            },
          ),
        ],
      ),
    );
  }

  void _showSourcePicker(
      BuildContext context, List<dynamic> sources, String currentSourceId) {
    HapticFeedback.mediumImpact();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topPad = MediaQuery.of(context).padding.top;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withOpacity(isDark ? 0.4 : 0.2),
      transitionDuration: const Duration(milliseconds: 250),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: SlideTransition(
            position:
                Tween<Offset>(begin: const Offset(0, -0.05), end: Offset.zero)
                    .animate(CurvedAnimation(
                        parent: animation, curve: Curves.easeOutQuart)),
            child: child,
          ),
        );
      },
      pageBuilder: (context, _, __) {
        return Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Positioned(
                top: topPad + 76, // 悬浮岛高度大致为 56, 12+56+8=76
                left: 16,
                right: 16,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.55,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E1E20).withOpacity(0.85)
                            : const Color(0xFFFFFFFF).withOpacity(0.9),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withOpacity(0.1)
                              : Colors.black.withOpacity(0.05),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(isDark ? 0.3 : 0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          )
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                            child: Row(
                              children: [
                                Icon(Icons.widgets_rounded,
                                    size: 18,
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.black54),
                                const SizedBox(width: 8),
                                Text(
                                  '切换漫画源',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                    color:
                                        isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${sources.length} 个可用',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? Colors.white54
                                        : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Flexible(
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              physics: const BouncingScrollPhysics(),
                              itemCount: sources.length,
                              separatorBuilder: (c, i) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (ctx, index) {
                                final source = sources[index];
                                final isSelected = source.id == currentSourceId;
                                return _SourceItem(
                                  name: source.name,
                                  url: source.baseUrl,
                                  isSelected: isSelected,
                                  isDark: isDark,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    ref
                                        .read(currentSourceIdProvider.notifier)
                                        .state = source.id;
                                    Navigator.pop(ctx);
                                  },
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── 悬浮顶栏（Dynamic Island 风格） ──────────────────────────────────────────────
class _FloatingTopBar extends StatelessWidget {
  final String sourceName;
  final bool isDark;
  final SortMode sortMode;
  final ValueNotifier<double> scrollOffset;
  final ValueNotifier<bool> isScrollingDown;
  final ValueChanged<SortMode> onSortChanged;
  final VoidCallback onSourceTap;
  final VoidCallback onSearchTap;

  const _FloatingTopBar({
    required this.sourceName,
    required this.isDark,
    required this.sortMode,
    required this.scrollOffset,
    required this.isScrollingDown,
    required this.onSortChanged,
    required this.onSourceTap,
    required this.onSearchTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return ValueListenableBuilder<bool>(
      valueListenable: isScrollingDown,
      builder: (context, isDown, child) {
        return ValueListenableBuilder<double>(
          valueListenable: scrollOffset,
          builder: (context, offset, _) {
            // 当向下滚动且偏移量大于100时，完全隐藏。向上滚动时恢复。
            final isHidden = isDown && offset > 100;
            final headerHeight = 64.0;

            return AnimatedPositioned(
              duration: const Duration(milliseconds: 350),
              curve: Curves.fastOutSlowIn,
              top: isHidden ? -(topPad + headerHeight * 2) : topPad + 12,
              left: 16,
              right: 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E1E20).withOpacity(0.7)
                          : const Color(0xFFFFFFFF).withOpacity(0.75),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withOpacity(0.1)
                            : Colors.black.withOpacity(0.05),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                        // 源选择器区
                        Expanded(
                          child: GestureDetector(
                            onTap: onSourceTap,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withOpacity(0.05)
                                    : Colors.black.withOpacity(0.03),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.widgets_rounded,
                                      size: 16,
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.black54),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      sourceName,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.2,
                                        color: isDark
                                            ? Colors.white.withOpacity(0.9)
                                            : Colors.black87,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.keyboard_arrow_down_rounded,
                                      size: 16,
                                      color: isDark
                                          ? Colors.white38
                                          : Colors.black38),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // 排序切换 (分段控制器风格)
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.black.withOpacity(0.2)
                                : Colors.black.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _SegmentBtn(
                                label: '热门',
                                isSelected: sortMode == SortMode.popular,
                                isDark: isDark,
                                onTap: () => onSortChanged(SortMode.popular),
                              ),
                              _SegmentBtn(
                                label: '最新',
                                isSelected: sortMode == SortMode.latest,
                                isDark: isDark,
                                onTap: () => onSortChanged(SortMode.latest),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // 搜索按钮
                        GestureDetector(
                          onTap: onSearchTap,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? Colors.white.withOpacity(0.08)
                                  : Colors.black.withOpacity(0.04),
                            ),
                            child: Icon(Icons.search_rounded,
                                size: 18,
                                color: isDark ? Colors.white : Colors.black),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ─── 排序 Segment 按钮 ───────────────────────────────────────────────────────────
class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _SegmentBtn(
      {required this.label,
      required this.isSelected,
      required this.isDark,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? Colors.white : Colors.black)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2))
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected
                ? (isDark ? Colors.black : Colors.white)
                : (isDark ? Colors.white54 : Colors.black54),
            letterSpacing: -0.1,
          ),
        ),
      ),
    );
  }
}

// ─── 极致源选择 Item ─────────────────────────────────────────────────────────────
class _SourceItem extends StatelessWidget {
  final String name;
  final String url;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _SourceItem({
    required this.name,
    required this.url,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutQuart,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: isSelected
              ? (isDark
                  ? Colors.white.withOpacity(0.12)
                  : Colors.black.withOpacity(0.06))
              : Colors.transparent,
          border: Border.all(
            color: isSelected
                ? (isDark ? Colors.white24 : Colors.black12)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? (isDark ? Colors.white : Colors.black)
                    : (isDark
                        ? Colors.white10
                        : Colors.black.withOpacity(0.05)),
              ),
              child: Center(
                child: Icon(
                  isSelected
                      ? Icons.blur_on_rounded
                      : Icons.bubble_chart_rounded,
                  color: isSelected
                      ? (isDark ? Colors.black : Colors.white)
                      : (isDark ? Colors.white54 : Colors.black54),
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    url,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white54 : Colors.black45,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
                ),
                child: Center(
                  child: Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── 重构漫画网格 (Sliver架构) ──────────────────────────────────────────────────
class _MangaGridSliver extends ConsumerStatefulWidget {
  final FutureProvider<List<Manga>> Function(int) provider;
  final String sourceId;

  const _MangaGridSliver(
      {super.key, required this.provider, required this.sourceId});

  @override
  ConsumerState<_MangaGridSliver> createState() => _MangaGridSliverState();
}

class _MangaGridSliverState extends ConsumerState<_MangaGridSliver> {
  final List<Manga> _mangas = [];
  int _page = 1;
  bool _isLoading = false;
  bool _isInitialLoading = true;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPage(1));
  }

  Future<void> _loadPage(int targetPage) async {
    if (!mounted) return;
    setState(() {
      if (targetPage == 1) {
        _isInitialLoading = true;
        _error = null;
      } else {
        _isLoading = true;
      }
    });

    try {
      final newMangas = await ref.read(widget.provider(targetPage).future);
      if (!mounted) return;

      setState(() {
        if (targetPage == 1) _mangas.clear();
        final existingIds = _mangas.map((m) => m.id).toSet();
        for (var m in newMangas) {
          if (!existingIds.contains(m.id)) {
            _mangas.add(m);
            existingIds.add(m.id);
          }
        }
        _hasMore = newMangas.isNotEmpty;
        _page = targetPage;
        _isInitialLoading = false;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isInitialLoading = false;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isInitialLoading) return _SkeletonGridSliver(isDark: isDark);

    if (_error != null && _mangas.isEmpty) {
      return SliverFillRemaining(
        child: _ErrorDisplay(
            error: _error!, isDark: isDark, onRetry: () => _loadPage(1)),
      );
    }

    if (_mangas.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.layers_clear_rounded,
                  size: 56, color: isDark ? Colors.white12 : Colors.black12),
              const SizedBox(height: 16),
              Text(
                '这里空空如也',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = _gridColumns(constraints.crossAxisExtent);
          return SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: 9 / 16,
              crossAxisSpacing: 16,
              mainAxisSpacing: 24,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index == _mangas.length) {
                  if (!_isLoading && _hasMore && _error == null) {
                    Future.microtask(() => _loadPage(_page + 1));
                  }
                  return _LoadingIndicator(isDark: isDark);
                }
                return _EnhancedMangaCard(
                  manga: _mangas[index],
                  index: index,
                );
              },
              childCount: _mangas.length + (_hasMore ? 1 : 0),
            ),
          );
        },
      ),
    );
  }

  int _gridColumns(double width) {
    if (width > 1200) return 7;
    if (width > 900) return 5;
    if (width > 600) return 4;
    return 3;
  }
}

// ─── 完美交互漫画卡片 ────────────────────────────────────────────────────────
class _EnhancedMangaCard extends StatelessWidget {
  final Manga manga;
  final int index;
  const _EnhancedMangaCard({required this.manga, required this.index});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/detail/${manga.sourceId}/${manga.id}');
      },
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: manga.coverUrl,
                fit: BoxFit.cover,
                httpHeaders: const {
                  'User-Agent':
                      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                },
                // 智能重采样：限制磁盘解码后的内存占用上限，防止 OOM
                memCacheWidth: 400,
                // fadeInDuration 使图片出现时有一定渐变，过渡更柔和
                fadeInDuration: const Duration(milliseconds: 300),
                placeholder: (context, url) {
                  return Container(
                    color: isDark ? Colors.white10 : Colors.black12,
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: isDark ? Colors.white30 : Colors.black26,
                        ),
                      ),
                    ),
                  );
                },
                errorWidget: (context, url, error) => Container(
                  color: isDark ? Colors.white10 : Colors.black12,
                  child: Icon(Icons.image_not_supported_outlined,
                      color: isDark ? Colors.white24 : Colors.black26,
                      size: 28),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            manga.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.25,
              letterSpacing: -0.2,
              color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingIndicator extends StatelessWidget {
  final bool isDark;
  const _LoadingIndicator({required this.isDark});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: isDark ? Colors.white30 : Colors.black26,
        ),
      ),
    );
  }
}

// ─── 重构骨架屏 ─────────────────────────────────────────────────────────────
class _SkeletonGridSliver extends StatelessWidget {
  final bool isDark;
  const _SkeletonGridSliver({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverLayoutBuilder(builder: (context, constraints) {
        int cols = 3;
        if (constraints.crossAxisExtent > 1200)
          cols = 7;
        else if (constraints.crossAxisExtent > 900)
          cols = 5;
        else if (constraints.crossAxisExtent > 600) cols = 4;

        return SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            childAspectRatio: 9 / 16,
            crossAxisSpacing: 16,
            mainAxisSpacing: 24,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => _SkeletonItem(isDark: isDark),
            childCount: cols * 3,
          ),
        );
      }),
    );
  }
}

class _SkeletonItem extends StatefulWidget {
  final bool isDark;
  const _SkeletonItem({required this.isDark});
  @override
  State<_SkeletonItem> createState() => _SkeletonItemState();
}

class _SkeletonItemState extends State<_SkeletonItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = widget.isDark
        ? Colors.white.withOpacity(0.04)
        : Colors.black.withOpacity(0.03);
    final hlColor = widget.isDark
        ? Colors.white.withOpacity(0.08)
        : Colors.black.withOpacity(0.06);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Color.lerp(baseColor, hlColor, _ctrl.value),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 14,
            width: double.infinity,
            decoration: BoxDecoration(
                color: Color.lerp(baseColor, hlColor, _ctrl.value),
                borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(height: 6),
          Container(
            height: 14,
            width: 80,
            decoration: BoxDecoration(
                color: Color.lerp(baseColor, hlColor, _ctrl.value),
                borderRadius: BorderRadius.circular(4)),
          ),
        ],
      ),
    );
  }
}

// ─── 顶级的错误展示 ──────────────────────────────────────────────────────────
class _ErrorDisplay extends StatelessWidget {
  final String error;
  final bool isDark;
  final VoidCallback onRetry;

  const _ErrorDisplay(
      {required this.error, required this.isDark, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    isDark ? Colors.red.withOpacity(0.1) : Colors.red.shade50,
              ),
              child: Icon(Icons.sensor_door_rounded,
                  size: 48, color: isDark ? Colors.red.shade300 : Colors.red),
            ),
            const SizedBox(height: 24),
            Text(
              '维度撕裂，连接中断',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              error,
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.5,
                color: isDark ? Colors.white54 : Colors.black54,
              ),
            ),
            const SizedBox(height: 32),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white : Colors.black,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                        color: (isDark ? Colors.white : Colors.black)
                            .withOpacity(0.2),
                        blurRadius: 16,
                        offset: const Offset(0, 6))
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded,
                        size: 18, color: isDark ? Colors.black : Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      '重新连接',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.black : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
