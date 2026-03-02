import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/glass_widgets.dart';
import '../../providers/reader_provider.dart';
import 'package:intl/intl.dart';
import '../shell/shell_page.dart' show isDesktopPlatform;

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final history = ref.watch(readingHistoryProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: PageBackground(
        orbs: [
          BackgroundOrb(
            color: const Color(0xFF636EF6),
            position: const Alignment(0.7, -0.5),
            size: 220,
          ),
          BackgroundOrb(
            color: const Color(0xFF8D95F8),
            position: const Alignment(-0.6, 0.4),
            size: 200,
          ),
        ],
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kContentMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PageTitle(
                    title: '历史',
                    actions: [
                      if (history.isNotEmpty)
                        GestureDetector(
                          onTap: () => _showClearDialog(context, ref),
                          child: GlassContainer(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            borderRadius: BorderRadius.circular(12),
                            blur: 15,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.delete_sweep_outlined,
                                    size: 15,
                                    color: isDark
                                        ? Colors.white54
                                        : Colors.black38),
                                const SizedBox(width: 4),
                                Text('清空',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? Colors.white54
                                          : Colors.black38,
                                    )),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  Expanded(
                    child: history.isEmpty
                        ? const EmptyStateWidget(
                            icon: Icons.history_rounded,
                            title: '还没有阅读记录',
                            subtitle: '开始阅读后会自动记录',
                          )
                        : ListView.builder(
                            padding: EdgeInsets.fromLTRB(
                                16, 0, 16, isDesktopPlatform ? 24 : 100),
                            itemCount: history.length,
                            itemBuilder: (context, index) {
                              final item = history[index];
                              return Dismissible(
                                key: Key('${item.sourceId}_${item.mangaId}'),
                                direction: DismissDirection.endToStart,
                                onDismissed: (_) {
                                  ref
                                      .read(readingHistoryProvider.notifier)
                                      .remove(item.sourceId, item.mangaId);
                                },
                                background: Container(
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 5),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: const Color(0xFFE05A64)
                                        .withOpacity(0.12),
                                  ),
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 24),
                                  child: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: Color(0xFFE05A64),
                                      size: 22),
                                ),
                                child: GlassCard(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  onTap: () => context.push(
                                      '/detail/${item.sourceId}/${item.mangaId}'),
                                  child: Row(
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                  isDark ? 0.3 : 0.1),
                                              blurRadius: 6,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: item.coverUrl.isEmpty
                                              ? _buildHistoryCover(isDark, showIcon: true)
                                              : CachedNetworkImage(
                                                  imageUrl: item.coverUrl,
                                                  width: 65,
                                                  height: 88,
                                                  fit: BoxFit.cover,
                                                  httpHeaders: const {
                                                    'User-Agent':
                                                        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                                                  },
                                                  placeholder: (_, __) =>
                                                      _buildHistoryCover(isDark),
                                                  errorWidget: (_, __, ___) =>
                                                      _buildHistoryCover(isDark, showIcon: true),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.mangaTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 15,
                                                color: isDark
                                                    ? Colors.white
                                                    : Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Row(
                                              children: [
                                                const Icon(
                                                    Icons
                                                        .bookmark_outline_rounded,
                                                    size: 13,
                                                    color:
                                                        Color(0xFF636EF6)),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    item.chapterTitle,
                                                    maxLines: 1,
                                                    overflow: TextOverflow
                                                        .ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: isDark
                                                          ? Colors.white54
                                                          : Colors.black45,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Row(
                                              children: [
                                                Icon(
                                                    Icons
                                                        .access_time_rounded,
                                                    size: 11,
                                                    color: isDark
                                                        ? Colors.white24
                                                        : Colors.black26),
                                                const SizedBox(width: 4),
                                                Text(
                                                  _formatTime(item.readTime),
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: isDark
                                                        ? Colors.white30
                                                        : Colors.black26,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chevron_right_rounded,
                                          size: 20,
                                          color: isDark
                                              ? Colors.white24
                                              : Colors.black26),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    if (diff.inDays < 7) return '${diff.inDays} 天前';
    return DateFormat('MM-dd HH:mm').format(time);
  }

  static Widget _buildHistoryCover(bool isDark, {bool showIcon = false}) {
    return Container(
      width: 65,
      height: 88,
      color: isDark
          ? Colors.white.withOpacity(0.05)
          : Colors.black.withOpacity(0.04),
      child: showIcon
          ? Icon(Icons.image_not_supported_outlined,
              size: 18, color: isDark ? Colors.white24 : Colors.black26)
          : null,
    );
  }

  void _showClearDialog(BuildContext context, WidgetRef ref) {
    showGlassConfirmSheet(
      context,
      icon: Icons.delete_sweep_outlined,
      title: '清空历史',
      subtitle: '确定要清空所有阅读历史吗？',
      confirmText: '清空',
      onConfirm: () => ref.read(readingHistoryProvider.notifier).clearAll(),
    );
  }
}
