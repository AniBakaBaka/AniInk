import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/glass_widgets.dart';
import '../../providers/favorites_provider.dart';
import '../shell/shell_page.dart' show isDesktopPlatform;

class BookshelfPage extends ConsumerWidget {
  const BookshelfPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final favorites = ref.watch(favoritesProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: PageBackground(
        orbs: [
          BackgroundOrb(
            color: const Color(0xFF636EF6),
            position: const Alignment(-0.7, -0.4),
            size: 220,
          ),
          BackgroundOrb(
            color: const Color(0xFF8D95F8),
            position: const Alignment(0.8, 0.5),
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
                    title: '书架',
                    actions: [
                      if (favorites.isNotEmpty)
                        Text(
                          '${favorites.length} 部',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white38 : Colors.black38,
                          ),
                        ),
                    ],
                  ),
                  Expanded(
                    child: favorites.isEmpty
                        ? const EmptyStateWidget(
                            icon: Icons.collections_bookmark_outlined,
                            title: '书架空空如也',
                            subtitle: '快去添加喜欢的漫画吧',
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final cols =
                                  responsiveGridColumns(constraints.maxWidth);
                              return GridView.builder(
                                padding: EdgeInsets.fromLTRB(
                                    16, 4, 16, isDesktopPlatform ? 24 : 100),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  childAspectRatio: 0.55,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 14,
                                ),
                                itemCount: favorites.length,
                                itemBuilder: (context, index) {
                                  final manga = favorites[index];
                                  return MangaCoverCard(
                                    imageUrl: manga.coverUrl,
                                    title: manga.title,
                                    onTap: () => context.push(
                                        '/detail/${manga.sourceId}/${manga.id}'),
                                    onLongPress: () => _showRemoveDialog(
                                        context, ref, manga.sourceId, manga.id),
                                  );
                                },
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

  void _showRemoveDialog(
      BuildContext context, WidgetRef ref, String sourceId, String mangaId) {
    showGlassConfirmSheet(
      context,
      icon: Icons.delete_outline_rounded,
      title: '移除收藏',
      subtitle: '确定要从书架中移除这部漫画吗？',
      confirmText: '移除',
      onConfirm: () =>
          ref.read(favoritesProvider.notifier).remove(sourceId, mangaId),
    );
  }
}
