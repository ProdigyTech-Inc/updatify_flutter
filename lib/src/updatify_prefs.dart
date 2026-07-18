import 'package:shared_preferences/shared_preferences.dart';

/// Internal helpers for the small amount of state Updatify persists locally.
class UpdatifyPrefs {
  const UpdatifyPrefs._();

  static String _lastOpenedKey(String projectId) =>
      'updatify.last_opened.$projectId';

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
