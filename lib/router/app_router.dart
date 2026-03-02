import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/chapter.dart';
import '../pages/shell/shell_page.dart';
import '../pages/home/home_page.dart';
import '../pages/search/search_page.dart';
import '../pages/bookshelf/bookshelf_page.dart';
import '../pages/history/history_page.dart';
import '../pages/settings/settings_page.dart';
import '../pages/detail/detail_page.dart';
import '../pages/reader/reader_page.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/home',
  routes: [
    ShellRoute(
      builder: (context, state, child) => ShellPage(child: child),
      routes: [
        GoRoute(
          path: '/home',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: HomePage(),
          ),
        ),
        GoRoute(
          path: '/bookshelf',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: BookshelfPage(),
          ),
        ),
        GoRoute(
          path: '/history',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: HistoryPage(),
          ),
        ),
        GoRoute(
          path: '/settings',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: SettingsPage(),
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/search',
      builder: (context, state) => const SearchPage(),
    ),
    GoRoute(
      path: '/detail/:sourceId/:mangaId',
      builder: (context, state) => DetailPage(
        sourceId: state.pathParameters['sourceId']!,
        mangaId: state.pathParameters['mangaId']!,
      ),
    ),
    GoRoute(
      path: '/reader/:sourceId/:chapterId',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return ReaderPage(
          sourceId: state.pathParameters['sourceId']!,
          chapterId: state.pathParameters['chapterId']!,
          mangaId: extra['mangaId'] as String,
          mangaTitle: extra['mangaTitle'] as String,
          chapterTitle: extra['chapterTitle'] as String,
          coverUrl: extra['coverUrl'] as String,
          chapters: extra['chapters'] as List<Chapter>,
          currentIndex: extra['currentIndex'] as int,
        );
      },
    ),
  ],
);
