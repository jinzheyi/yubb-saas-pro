class MemeItem {
  const MemeItem({
    required this.id,
    required this.title,
    required this.url,
    required this.thumbUrl,
    required this.width,
    required this.height,
    required this.mimeType,
    required this.category,
    this.tags = const <String>[],
  });

  final String id;
  final String title;
  final String url;
  final String thumbUrl;
  final int width;
  final int height;
  final String mimeType;
  final String category;
  final List<String> tags;
}
