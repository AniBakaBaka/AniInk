import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/glass_widgets.dart';
import '../../models/chapter.dart';
import '../../models/manga_detail.dart';
import '../../providers/manga_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/reader_provider.dart';

const _kHttpHeaders = {
  'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
};

class DetailPage extends ConsumerWidget {
  final String sourceId;
  final String mangaId;

  const DetailPage({
    super.key,
    required this.sourceId,
    required this.mangaId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final detailAsync = ref.watch(
      mangaDetailProvider(
        MangaDetailQuery(sourceId: sourceId, mangaId: mangaId),
      ),
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: detailAsync.when(
        data: (detail) => _buildContent(context, ref, detail, isDark),
        loading: () => PageBackground(
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.6),
            ),
          ),
        ),
        error: (e, _) => PageBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off_rounded,
                    size: 56, color: isDark ? Colors.white24 : Colors.black26),
                const SizedBox(height: 16),
                Text('加载失败',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: isDark ? Colors.white54 : Colors.black45)),
                const SizedBox(height: 16),
                GlassButton(
                  text: '重试',
                  icon: Icons.refresh_rounded,
                  onPressed: () => ref.invalidate(mangaDetailProvider(
                    MangaDetailQuery(sourceId: sourceId, mangaId: mangaId),
                  )),
                ),
                const SizedBox(height: 12),
                GlassButton(
                  text: '返回',
                  icon: Icons.arrow_back_rounded,
                  gradient: false,
                  onPressed: () => context.pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, WidgetRef ref, MangaDetail detail, bool isDark) {
    final manga = detail.manga;
    final chapters = detail.chapters;
    final isFav = ref.watch(favoritesProvider.select(
      (list) => list.any((m) => m.sourceId == sourceId && m.id == mangaId),
    ));
    final lastRead = ref.watch(readingHistoryProvider.select(
      (list) {
        for (final h in list) {
          if (h.sourceId == sourceId && h.mangaId == mangaId) return h;
        }
        return null;
      },
    ));

    return Stack(
      children: [
        Positioned.fill(
          child: manga.coverUrl.isEmpty
              ? Container(
                  color: isDark
                      ? const Color(0xFF0F1114)
                      : const Color(0xFFF2F3F5))
              : CachedNetworkImage(
                  imageUrl: manga.coverUrl,
                  fit: BoxFit.cover,
                  httpHeaders: _kHttpHeaders,
                  errorWidget: (_, __, ___) => Container(
                      color: isDark
                          ? const Color(0xFF0F1114)
                          : const Color(0xFFF2F3F5)),
                ),
        ),
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.3, 1.0],
                  colors: isDark
                      ? [
                          Colors.black.withOpacity(0.5),
                          Colors.black.withOpacity(0.7),
                          Colors.black.withOpacity(0.85),
                        ]
                      : [
                          Colors.white.withOpacity(0.5),
                          Colors.white.withOpacity(0.7),
                          Colors.white.withOpacity(0.9),
                        ],
                ),
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kContentMaxWidth),
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 0,
                  floating: true,
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  leading: _buildCircleButton(
                    context,
                    icon: Icons.arrow_back_ios_new_rounded,
                    isDark: isDark,
                    onTap: () => context.pop(),
                  ),
                  actions: [
                    _buildCircleButton(
                      context,
                      icon: isFav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      isDark: isDark,
                      color: isFav ? const Color(0xFFE05A64) : null,
                      onTap: () =>
                          ref.read(favoritesProvider.notifier).toggle(manga),
                    ),
                  ],
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black
                                    .withOpacity(isDark ? 0.5 : 0.2),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                                spreadRadius: -4,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: manga.coverUrl.isEmpty
                                ? _buildCoverPlaceholder(isDark, showIcon: true)
                                : CachedNetworkImage(
                                    imageUrl: manga.coverUrl,
                                    width: 130,
                                    height: 185,
                                    fit: BoxFit.cover,
                                    httpHeaders: _kHttpHeaders,
                                    placeholder: (_, __) =>
                                        _buildCoverPlaceholder(isDark),
                                    errorWidget: (_, __, ___) =>
                                        _buildCoverPlaceholder(isDark,
                                            showIcon: true),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                manga.title,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black87,
                                  height: 1.2,
                                ),
                              ),
                              if (manga.author.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                _buildInfoRow(Icons.person_outline_rounded,
                                    manga.author, isDark),
                              ],
                              if (manga.status.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                _buildInfoRow(Icons.schedule_rounded,
                                    manga.status, isDark),
                              ],
                              if (manga.tags.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 5,
                                  runSpacing: 5,
                                  children: manga.tags.take(5).map((tag) {
                                    return GlassChip(label: tag);
                                  }).toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (chapters.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: GlassButton(
                        text: lastRead != null ? '继续阅读' : '开始阅读',
                        icon: Icons.play_arrow_rounded,
                        onPressed: () {
                          var index = 0;
                          if (lastRead != null) {
                            final i = chapters
                                .indexWhere((c) => c.id == lastRead.chapterId);
                            if (i >= 0) index = i;
                          }
                          _openReader(context, chapters, index, manga.title,
                              manga.coverUrl);
                        },
                      ),
                    ),
                  ),
                if (manga.description.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: GlassCard(
                        padding: const EdgeInsets.all(16),
                        margin: EdgeInsets.zero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('简介',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : Colors.black87,
                                )),
                            const SizedBox(height: 8),
                            Text(
                              manga.description,
                              maxLines: 6,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.6,
                                color: isDark ? Colors.white60 : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: SectionHeader(
                      title: '章节列表',
                      trailing: Text(
                        '共 ${chapters.length} 章',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white30 : Colors.black26,
                        ),
                      ),
                    ),
                  ),
                ),
                chapters.isEmpty
                    ? const SliverToBoxAdapter(
                        child: EmptyStateWidget(
                          icon: Icons.menu_book_outlined,
                          title: '暂无章节',
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final ch = chapters[index];
                            final isRead = lastRead?.chapterId == ch.id;
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 2),
                              child: GlassCard(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                onTap: () => _openReader(context, chapters,
                                    index, manga.title, manga.coverUrl),
                                child: Row(
                                  children: [
                                    if (isRead)
                                      Container(
                                        width: 3,
                                        height: 16,
                                        margin:
                                            const EdgeInsets.only(right: 10),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(2),
                                          color: const Color(0xFF636EF6),
                                        ),
                                      ),
                                    Expanded(
                                      child: Text(
                                        ch.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: isRead
                                              ? const Color(0xFF636EF6)
                                              : (isDark
                                                  ? Colors.white70
                                                  : Colors.black87),
                                          fontWeight: isRead
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: isRead
                                          ? const Color(0xFF636EF6)
                                              .withOpacity(0.4)
                                          : (isDark
                                              ? Colors.white24
                                              : Colors.black26),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          childCount: chapters.length,
                        ),
                      ),
                const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCircleButton(BuildContext context,
      {required IconData icon,
      required bool isDark,
      Color? color,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(8),
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withOpacity(0.1)
              : Colors.black.withOpacity(0.05),
          shape: BoxShape.circle,
          border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.08)
                : Colors.black.withOpacity(0.04),
          ),
        ),
        child: Icon(icon,
            size: 18, color: color ?? (isDark ? Colors.white : Colors.black87)),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 15, color: isDark ? Colors.white38 : Colors.black38),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white54 : Colors.black45,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCoverPlaceholder(bool isDark, {bool showIcon = false}) {
    return Container(
      width: 130,
      height: 185,
      color: isDark
          ? Colors.white.withOpacity(0.05)
          : Colors.black.withOpacity(0.04),
      child: showIcon
          ? Icon(Icons.image_not_supported_outlined,
              color: isDark ? Colors.white24 : Colors.black26)
          : null,
    );
  }

  void _openReader(BuildContext context, List<Chapter> chapters, int index,
      String mangaTitle, String coverUrl) {
    final chapter = chapters[index];
    context.push(
      '/reader/$sourceId/${Uri.encodeComponent(chapter.id)}',
      extra: {
        'mangaId': mangaId,
        'mangaTitle': mangaTitle,
        'chapterTitle': chapter.title,
        'coverUrl': coverUrl,
        'chapters': chapters,
        'currentIndex': index,
      },
    );
  }
}
