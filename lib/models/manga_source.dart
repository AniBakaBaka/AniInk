class MangaSource {
  final String id;
  final String name;
  final String baseUrl;
  final String iconUrl;
  final String language;
  final bool supportsLatest;

  const MangaSource({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.iconUrl = '',
    this.language = 'zh',
    this.supportsLatest = true,
  });
}
