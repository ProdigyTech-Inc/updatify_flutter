import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models/updatify_post.dart';

class UpdatifyService {
  static const _baseUrl = 'https://updatify.io/api/v1';

  static Future<List<UpdatifyPost>> fetchPosts(
    String projectId,
    String apiToken,
  ) async {
    final uri = Uri.parse('$_baseUrl/projects/$projectId/updates');
    final response = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $apiToken'},
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to load updates: ${response.statusCode}');
    }

    final Map<String, dynamic> json = jsonDecode(response.body);
    final List<dynamic> data = json['data'];
    return data
        .map((e) => UpdatifyPost.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
