class ReadingHistory {
  final String mangaId;
  final String sourceId;
  final String mangaTitle;
  final String coverUrl;
  final String chapterId;
  final String chapterTitle;
  final int pageIndex;
  final DateTime readTime;

  const ReadingHistory({
    required this.mangaId,
    required this.sourceId,
    required this.mangaTitle,
    required this.coverUrl,
    required this.chapterId,
    required this.chapterTitle,
    this.pageIndex = 0,
    required this.readTime,
  });

  Map<String, dynamic> toJson() => {
        'mangaId': mangaId,
        'sourceId': sourceId,
        'mangaTitle': mangaTitle,
        'coverUrl': coverUrl,
        'chapterId': chapterId,
        'chapterTitle': chapterTitle,
        'pageIndex': pageIndex,
        'readTime': readTime.toIso8601String(),
      };

  factory ReadingHistory.fromJson(Map<String, dynamic> json) => ReadingHistory(
        mangaId: json['mangaId'] as String,
        sourceId: json['sourceId'] as String,
        mangaTitle: json['mangaTitle'] as String,
        coverUrl: json['coverUrl'] as String? ?? '',
        chapterId: json['chapterId'] as String,
        chapterTitle: json['chapterTitle'] as String? ?? '',
        pageIndex: json['pageIndex'] as int? ?? 0,
        readTime: DateTime.parse(json['readTime'] as String),
      );
}
