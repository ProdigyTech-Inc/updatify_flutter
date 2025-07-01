enum PostType {
  bugfix,
  update,
}

class UpdatifyPost {
  const UpdatifyPost({
    required this.id,
    required this.type,
    required this.createdAt,
    required this.title,
    this.author,
    this.imageUrl,
    this.body,
  });

  final String id;
  final PostType type;
  final DateTime createdAt;
  final String title;
  final String? author;
  final String? imageUrl;
  final String? body;
}
