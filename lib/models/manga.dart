class Manga {
  final String id;
  final String title;
  final String coverUrl;
  final String author;
  final String description;
  final String sourceId;
  final List<String> tags;
  final String status;

  const Manga({
    required this.id,
    required this.title,
    this.coverUrl = '',
    this.author = '',
    this.description = '',
    required this.sourceId,
    this.tags = const [],
    this.status = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'coverUrl': coverUrl,
        'author': author,
        'description': description,
        'sourceId': sourceId,
        'tags': tags,
        'status': status,
      };

  factory Manga.fromJson(Map<String, dynamic> json) => Manga(
        id: json['id'] as String,
        title: json['title'] as String,
        coverUrl: json['coverUrl'] as String? ?? '',
        author: json['author'] as String? ?? '',
        description: json['description'] as String? ?? '',
        sourceId: json['sourceId'] as String,
        tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
        status: json['status'] as String? ?? '',
      );
}
