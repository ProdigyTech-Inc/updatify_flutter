import 'updatify_post.dart';

/// Project-level widget settings returned alongside the updates list.
///
/// These are configured on the Updatify dashboard and let the server steer the
/// widget without a client change.
class UpdatifyConfig {
  const UpdatifyConfig({
    this.votingEnabled = true,
    this.autoShowEnabled = false,
    this.widgetTitle,
  });

  /// Whether voting controls should be shown. Defaults to `true` when the
  /// server omits the field.
  final bool votingEnabled;

  /// Whether the popup should open on its own once unseen updates exist.
  ///
  /// Defaults to `false` when the server omits the field, so a project that has
  /// not enabled it never surprises users with a popup. See
  /// [maybeShowUpdatifyPopup].
  final bool autoShowEnabled;

  /// A custom title for the updates popup, or `null` when unset (callers then
  /// fall back to their own default).
  final String? widgetTitle;

  factory UpdatifyConfig.fromJson(Map<String, dynamic> json) {
    final title = json['widget_title'] as String?;
    return UpdatifyConfig(
      votingEnabled: json['voting_enabled'] as bool? ?? true,
      autoShowEnabled: json['auto_show_enabled'] as bool? ?? false,
      widgetTitle: (title != null && title.trim().isNotEmpty) ? title : null,
    );
  }
}

/// The full result of fetching a project's updates: the [posts] plus the
/// project [config].
class UpdatifyUpdates {
  const UpdatifyUpdates({
    required this.posts,
    required this.config,
  });

  final List<UpdatifyPost> posts;
  final UpdatifyConfig config;
}
