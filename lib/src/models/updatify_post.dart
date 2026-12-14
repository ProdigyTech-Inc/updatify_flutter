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
    this.audiences = const [],
  });

  final String id;
  final PostType type;
  final DateTime createdAt;
  final String title;
  final String? author;
  final String? imageUrl;
  final String? body;

  /// The audiences this post is aimed at. Empty when it is meant for everyone.
  final List<UpdatifyAudience> audiences;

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
      audiences: (json['audiences'] as List<dynamic>? ?? const [])
          .map((e) => UpdatifyAudience.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// An audience a post is aimed at, as defined under Site Settings - Audiences
/// on the Updatify dashboard.
class UpdatifyAudience {
  const UpdatifyAudience({
    required this.id,
    required this.name,
    required this.slug,
    this.color,
  });

  final String id;

  /// Display name.
  final String name;

  /// Slug, usable in the `audiences` filter.
  final String slug;

  /// Badge color as a hex string like `#RRGGBB`, or `null` when unset.
  final String? color;

  factory UpdatifyAudience.fromJson(Map<String, dynamic> json) {
    return UpdatifyAudience(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      color: json['color'] as String?,
    );
  }
}
