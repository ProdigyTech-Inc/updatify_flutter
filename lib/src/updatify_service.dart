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

  static const _baseUrl = 'https://updatify.io/api/v1';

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

  /// Releases the underlying [http.Client] if it was created by this instance.
  void dispose() {
    if (_ownsClient) _client.close();
  }
}
