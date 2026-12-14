import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models/updatify_config.dart';
import 'models/updatify_post.dart';
import 'models/vote_type.dart';

/// Client for the Updatify API.
///
/// Create one directly, optionally supplying your own [http.Client] (useful for
/// testing or custom networking configuration):
///
/// ```dart
/// final service = UpdatifyService();
/// final posts = await service.fetchPosts(projectId);
/// service.dispose();
/// ```
class UpdatifyService {
  /// Creates an [UpdatifyService].
  ///
  /// If [client] is omitted, an internal [http.Client] is created and owned by
  /// this instance; call [dispose] to close it. A caller-supplied [client] is
  /// left for the caller to manage.
  UpdatifyService({http.Client? client})
      : _client = client ?? http.Client(),
        _ownsClient = client == null;

  static const _host = 'https://updatify.io';
  static const _baseUrl = '$_host/api/v1';

  final http.Client _client;
  final bool _ownsClient;

  /// Fetches the updates for [projectId] together with the project [config]
  /// (voting toggle, widget title).
  ///
  /// Pass [audiences] (slugs or ids) to receive only the updates aimed at those
  /// audiences plus the updates meant for everyone. When `null` or empty, every
  /// update is returned.
  Future<UpdatifyUpdates> fetchUpdates(
    String projectId, {
    List<String>? audiences,
  }) async {
    final uri = Uri.parse('$_baseUrl/projects/$projectId/updates')
        .replace(queryParameters: _audienceQuery(audiences));
    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to load updates: ${response.statusCode}');
    }

    final Map<String, dynamic> json = jsonDecode(response.body);
    final List<dynamic> data = json['data'];
    final posts = data
        .map((e) => UpdatifyPost.fromJson(e as Map<String, dynamic>))
        .toList();
    final config = json['config'] is Map<String, dynamic>
        ? UpdatifyConfig.fromJson(json['config'] as Map<String, dynamic>)
        : const UpdatifyConfig();
    return UpdatifyUpdates(posts: posts, config: config);
  }

  /// Fetches just the list of updates for [projectId].
  ///
  /// A thin wrapper over [fetchUpdates] for callers that don't need the
  /// project config.
  Future<List<UpdatifyPost>> fetchPosts(
    String projectId, {
    List<String>? audiences,
  }) async {
    return (await fetchUpdates(projectId, audiences: audiences)).posts;
  }

  /// Returns the number of published updates for [projectId] created after
  /// [since].
  ///
  /// Backs the trigger's "new updates" indicator without fetching the full
  /// post list. [audiences] filters the count the same way as [fetchUpdates].
  Future<int> countUpdatesSince(
    String projectId,
    DateTime since, {
    List<String>? audiences,
  }) async {
    final seconds = since.millisecondsSinceEpoch ~/ 1000;
    final uri =
        Uri.parse('$_baseUrl/projects/$projectId/updates_since').replace(
      queryParameters: {'time': '$seconds', ...?_audienceQuery(audiences)},
    );
    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to load updates count: ${response.statusCode}');
    }

    final Map<String, dynamic> json = jsonDecode(response.body);
    return json['result'] as int;
  }

  /// The `audience` query parameter for [audiences], or `null` when there is
  /// nothing to filter by.
  static Map<String, String>? _audienceQuery(List<String>? audiences) {
    final values =
        audiences?.map((a) => a.trim()).where((a) => a.isNotEmpty).toList();
    if (values == null || values.isEmpty) return null;
    return {'audience': values.join(',')};
  }

  /// Reports that the update [updateId] was viewed by [trackingTargetId].
  ///
  /// Best-effort: throws only on a transport error, which callers typically
  /// ignore.
  Future<void> trackUpdateView({
    required String projectId,
    required String updateId,
    required String trackingTargetId,
  }) async {
    final uri = Uri.parse('$_host/api/projects/$projectId/updates/$updateId/track');
    await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'tracking_target_id': trackingTargetId}),
    );
  }

  /// Casts [reaction] on the update [updateId] on behalf of [trackingTargetId].
  ///
  /// The endpoint toggles: sending the same reaction that is already active
  /// clears it, switching sends the new one. Returns the reaction now recorded,
  /// or `null` when the vote was toggled off.
  Future<VoteType?> vote({
    required String projectId,
    required String updateId,
    required String trackingTargetId,
    required VoteType reaction,
  }) async {
    final uri = Uri.parse('$_host/api/projects/$projectId/updates/$updateId/vote');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'tracking_target_id': trackingTargetId,
        'reaction': reaction.apiValue,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to vote: ${response.statusCode}');
    }

    final Map<String, dynamic> json = jsonDecode(response.body);
    return VoteType.fromApiValue(json['reaction'] as String?);
  }

  /// Releases the underlying [http.Client] if it was created by this instance.
  void dispose() {
    if (_ownsClient) _client.close();
  }
}
