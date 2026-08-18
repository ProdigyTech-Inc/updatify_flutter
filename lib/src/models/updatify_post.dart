/// Helpers over a project's posts.
extension UpdatifyPostList on Iterable<UpdatifyPost> {
  /// The most recently created post, or `null` when there are none.
  ///
  /// Computed rather than taken from the response order, which is not
  /// guaranteed.
  UpdatifyPost? get newest {
    UpdatifyPost? result;
    for (final post in this) {
      if (result == null || post.createdAt.isAfter(result.createdAt)) {
        result = post;
      }
    }
    return result;
  }
}

enum PostType {
  update,
  announcement,
  bugfix,
  featureHighlight,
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

  factory UpdatifyPost.fromJson(Map<String, dynamic> json) {
    return UpdatifyPost(
      id: json['id'] as String,
      type: switch (json['post_type'] as String?) {
        'bugfix' => PostType.bugfix,
        'announcement' => PostType.announcement,
        'feature_highlight' => PostType.featureHighlight,
        _ => PostType.update,
      },
      createdAt: DateTime.parse(json['created_at'] as String),
      title: json['title'] as String,
      author: json['author'] as String?,
      imageUrl: json['heroimage'] as String?,
      body: json['body'] as String?,
    );
  }
}
