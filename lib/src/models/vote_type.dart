/// A reaction a user can cast on an update.
enum VoteType {
  /// A positive reaction (`upvote` in the API).
  up('upvote'),

  /// A negative reaction (`downvote` in the API).
  down('downvote');

  const VoteType(this.apiValue);

  /// The value sent to and received from the Updatify API.
  final String apiValue;

  /// Parses an API reaction string into a [VoteType], or `null` for a missing
  /// or unrecognized value (the API returns `null` when a vote is toggled off).
  static VoteType? fromApiValue(String? value) {
    return switch (value) {
      'upvote' => VoteType.up,
      'downvote' => VoteType.down,
      _ => null,
    };
  }
}
