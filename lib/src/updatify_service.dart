import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models/updatify_post.dart';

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

  /// Fetches the list of updates for [projectId].
  Future<List<UpdatifyPost>> fetchPosts(String projectId) async {
    final uri = Uri.parse('$_baseUrl/projects/$projectId/updates');
    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to load updates: ${response.statusCode}');
    }

    final Map<String, dynamic> json = jsonDecode(response.body);
    final List<dynamic> data = json['data'];
    return data
        .map((e) => UpdatifyPost.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns the number of published updates for [projectId] created after
  /// [since].
  ///
  /// Backs the trigger's "new updates" indicator without fetching the full
  /// post list.
  Future<int> countUpdatesSince(String projectId, DateTime since) async {
    final seconds = since.millisecondsSinceEpoch ~/ 1000;
    final uri = Uri.parse('$_baseUrl/projects/$projectId/updates_since')
        .replace(queryParameters: {'time': '$seconds'});
    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to load updates count: ${response.statusCode}');
    }

    final Map<String, dynamic> json = jsonDecode(response.body);
    return json['result'] as int;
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

  /// Releases the underlying [http.Client] if it was created by this instance.
  void dispose() {
    if (_ownsClient) _client.close();
  }
}
