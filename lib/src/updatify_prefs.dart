import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models/vote_type.dart';

/// Internal helpers for the small amount of state Updatify persists locally.
class UpdatifyPrefs {
  const UpdatifyPrefs._();

  static String _lastOpenedKey(String projectId) =>
      'updatify.last_opened.$projectId';

  static String _votesKey(String projectId) => 'updatify.votes.$projectId';

  /// The votes this device has cast for [projectId], keyed by update id.
  ///
  /// Purely a local mirror so the popup can show which way the user already
  /// voted; the server is the source of truth. Unrecognized entries are
  /// skipped.
  static Future<Map<String, VoteType>> votes(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_votesKey(projectId));
    if (raw == null) return {};
    final Map<String, dynamic> decoded = jsonDecode(raw);
    final result = <String, VoteType>{};
    decoded.forEach((updateId, value) {
      final vote = VoteType.fromApiValue(value as String?);
      if (vote != null) result[updateId] = vote;
    });
    return result;
  }

  /// Records (or, when [vote] is `null`, forgets) this device's vote on
  /// [updateId] within [projectId].
  static Future<void> setVote(
    String projectId,
    String updateId,
    VoteType? vote,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await votes(projectId);
    if (vote == null) {
      current.remove(updateId);
    } else {
      current[updateId] = vote;
    }
    final encoded = jsonEncode(
      current.map((id, v) => MapEntry(id, v.apiValue)),
    );
    await prefs.setString(_votesKey(projectId), encoded);
  }

  /// Records the current time as when [projectId]'s updates were last opened.
  static Future<void> setLastOpenedNow(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final nowSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await prefs.setInt(_lastOpenedKey(projectId), nowSeconds);
  }

  /// The last time [projectId]'s updates were opened, or `null` if never.
  static Future<DateTime?> lastOpened(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    final seconds = prefs.getInt(_lastOpenedKey(projectId));
    if (seconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  }

  /// Forgets [projectId]'s last-opened time, so all current updates count as
  /// unseen again.
  static Future<void> clearLastOpened(String projectId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastOpenedKey(projectId));
  }
}
