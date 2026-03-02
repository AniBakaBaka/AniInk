import 'manga.dart';
import 'chapter.dart';

class MangaDetail {
  final Manga manga;
  final List<Chapter> chapters;

  const MangaDetail({
    required this.manga,
    required this.chapters,
  });
}
