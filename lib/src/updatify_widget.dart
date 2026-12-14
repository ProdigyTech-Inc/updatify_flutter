import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:intl/intl.dart' show DateFormat;
import 'package:markdown_rich_text/markdown_rich_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:updatify_flutter/src/material_localizations_fallback.dart';
import 'package:updatify_flutter/src/models/updatify_config.dart';
import 'package:updatify_flutter/src/models/updatify_post.dart';
import 'package:updatify_flutter/src/models/vote_type.dart';
import 'package:updatify_flutter/src/styles/updatify_post_decoration.dart';
import 'package:updatify_flutter/src/updatify_prefs.dart';
import 'package:updatify_flutter/src/updatify_service.dart';
import 'package:uuid/uuid.dart';
import 'package:visibility_detector/visibility_detector.dart';

export 'package:updatify_flutter/src/models/updatify_config.dart';
export 'package:updatify_flutter/src/updatify_auto_show.dart';
export 'package:updatify_flutter/src/models/updatify_post.dart';
export 'package:updatify_flutter/src/models/vote_type.dart';
export 'package:updatify_flutter/src/styles/updatify_post_decoration.dart';
export 'package:updatify_flutter/src/updatify_service.dart';
export 'package:updatify_flutter/src/updatify_trigger.dart';

/// The title shown when neither a caller-supplied title nor a server-provided
/// [UpdatifyConfig.widgetTitle] is available.
const String kDefaultUpdatifyTitle = 'Your recent updates';

/// Builds the vote control shown on each post.
///
/// [currentVote] is the viewer's active vote for the post, or `null` if they
/// have not voted. [onVote] casts a vote; calling it with the already-active
/// [VoteType] clears it. All networking and local persistence live behind
/// [onVote], so the builder only renders the control and forwards taps.
typedef UpdatifyVoteBuilder = Widget Function(
  BuildContext context,
  VoteType? currentVote,
  void Function(VoteType vote) onVote,
);

/// Displays a dialog containing a list of Updatify posts fetched from the API.
///
/// This function opens a Dialog that shows an UpdatifyWidget,
/// providing customization for appearance and behavior through a variety of parameters.
///
/// Parameters:
///   - [projectId]: The unique identifier of the Updatify project.
///   - [audiences]: Audience slugs or ids to filter by. Only updates aimed at
///     these audiences, plus updates meant for everyone, are shown. When
///     `null` or empty, every update is shown.
///   - [itemDecoration]: Decoration for each post.
///   - [itemBuilder]: Optional custom builder for creating a widget for each post.
///   - [dividerBuilder]: Optional builder for creating a divider between posts.
///   - [controller]: Optional scroll controller for the list view.
///   - [reverse]: Whether the list is displayed in reverse order; defaults to `false`.
///   - [physics]: Optional scroll physics for the list view.
///   - [backgroundColor]: Background color of the dialog.
///   - [elevation]: Elevation (shadow) value of the dialog.
///   - [shape]: Shape border of the dialog.
///   - [borderRadius]: Convenience for rounding the dialog corners. Ignored if
///     [shape] is provided.
///   - [insetPadding]: Padding around the dialog inset.
///   - [semanticLabel]: Semantic label for accessibility purposes.
///   - [barrierDismissible]: Indicates if tapping outside dismisses the dialog.
///   - [barrierColor]: Color for the modal barrier.
///   - [barrierLabel]: Semantic label for the modal barrier.
///   - [useRootNavigator]: Whether to push the dialog onto the root navigator
///     so it covers the whole app rather than an enclosing nested navigator.
///     Defaults to `true`.
///   - [title]: Title text for the dialog.
///   - [titleStyle]: Text style for the title.
///   - [titlePadding]: Padding for the title container.
///   - [titleDecoration]: Decoration for the title container.
///   - [showCloseButton]: Determines whether a close button is displayed; defaults to `true`.
///   - [closeButtonColor]: Color of the close button.
///   - [closeButtonStyle]: Style for the close button.
///   - [contentPadding]: Padding inside the content area of the dialog.
///   - [contentMargin]: Margin around the content area of the dialog.
///   - [width]: Width of the dialog content; defaults to the maximum width
///     allowed by the dialog constraints.
///   - [service]: Optional service used to fetch posts. When omitted, the
///     widget creates and owns its own [UpdatifyService].
///   - [enablePostViewTracking]: Whether to report a view for each post the
///     first time it appears; defaults to `true`.
///   - [voteBuilder]: Optional custom builder for the vote control. When
///     omitted, a default thumbs up/down control is shown. Voting itself is
///     controlled by the project's dashboard setting.
Future<void> showUpdatifyDialog(
  BuildContext context, {
  required String projectId,
  List<String>? audiences,
  UpdatifyPostDecoration itemDecoration = const UpdatifyPostDecoration(),
  Widget Function(BuildContext, UpdatifyPost)? itemBuilder,
  WidgetBuilder? dividerBuilder,
  ScrollController? controller,
  bool reverse = false,
  ScrollPhysics? physics,
  Color? backgroundColor,
  double? elevation,
  ShapeBorder? shape,
  BorderRadiusGeometry? borderRadius,
  EdgeInsets? insetPadding,
  String? semanticLabel,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useRootNavigator = true,
  String? title,
  TextStyle? titleStyle,
  EdgeInsetsGeometry? titlePadding,
  Decoration? titleDecoration,
  bool showCloseButton = true,
  Color? closeButtonColor,
  ButtonStyle? closeButtonStyle,
  EdgeInsetsGeometry? contentPadding,
  EdgeInsetsGeometry? contentMargin,
  double? width,
  UpdatifyService? service,
  bool enablePostViewTracking = true,
  UpdatifyVoteBuilder? voteBuilder,
}) {
  return showDialog(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor,
    barrierLabel: barrierLabel,
    useRootNavigator: useRootNavigator,
    // A local title that the server config can fill in when the caller hasn't
    // supplied one. Held in the builder scope so it survives StatefulBuilder
    // rebuilds.
    builder: (context) {
      String? serverTitle;
      return MaterialLocalizationsFallback(
        child: StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            backgroundColor: backgroundColor,
            elevation: elevation,
            shape: shape ??
                (borderRadius != null
                    ? RoundedRectangleBorder(borderRadius: borderRadius)
                    : null),
            clipBehavior: Clip.antiAlias,
            insetPadding: insetPadding,
            semanticLabel: semanticLabel,
            titlePadding: EdgeInsets.zero,
            title: Container(
              padding: titlePadding ??
                  EdgeInsets.fromLTRB(16, 8, showCloseButton ? 8 : 16, 0),
              decoration: titleDecoration ??
                  BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
              child: Row(
                spacing: 4,
                children: [
                  Expanded(
                    child: Text(
                      title ?? serverTitle ?? kDefaultUpdatifyTitle,
                      style: titleStyle,
                    ),
                  ),
                  if (showCloseButton)
                    CloseButton(
                      color: closeButtonColor,
                      style: closeButtonStyle,
                    ),
                ],
              ),
            ),
            contentPadding: contentMargin ?? EdgeInsets.zero,
            content: SizedBox(
              width: width ?? double.maxFinite,
              child: UpdatifyWidget(
                projectId: projectId,
                audiences: audiences,
                service: service,
                enablePostViewTracking: enablePostViewTracking,
                voteBuilder: voteBuilder,
                onConfig: (config) {
                  if (title == null && config.widgetTitle != serverTitle) {
                    setState(() => serverTitle = config.widgetTitle);
                  }
                },
                itemDecoration: itemDecoration,
                itemBuilder: itemBuilder,
                dividerBuilder: dividerBuilder,
                controller: controller,
                reverse: reverse,
                physics: physics,
                padding: contentPadding ?? const EdgeInsets.only(bottom: 16),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// How [UpdatifyTrigger] presents the updates: as a centered modal dialog
/// ([showUpdatifyDialog]) or a bottom sheet ([showUpdatifyBottomSheet]).
enum UpdatifyPopupType {
  /// A centered [AlertDialog]. The default; suits wide/desktop layouts.
  modal,

  /// A modal bottom sheet that rises from the bottom edge; suits mobile.
  bottomSheet,
}

/// Presents a list of Updatify posts in a modal bottom sheet.
///
/// A mobile-friendly alternative to [showUpdatifyDialog] that shares the same
/// post rendering and customization. Parameters mirror [showUpdatifyDialog]
/// where they apply, plus bottom-sheet specifics:
///   - [heightFactor]: The sheet's maximum height as a fraction of the screen;
///     it shrinks to fit shorter content. Defaults to `0.85`.
///   - [showDragHandle]: Whether to show the drag handle. Defaults to `false`.
///   - [isScrollControlled], [useSafeArea], [isDismissible], [enableDrag]: See
///     [showModalBottomSheet].
///   - [useRootNavigator]: Whether to push the sheet onto the root navigator so
///     it covers the whole app rather than an enclosing nested navigator.
///     Defaults to `true`, unlike [showModalBottomSheet].
///   - [borderRadius]: Rounds the sheet's top corners. Defaults to a 16px
///     top radius.
Future<void> showUpdatifyBottomSheet(
  BuildContext context, {
  required String projectId,
  List<String>? audiences,
  UpdatifyPostDecoration itemDecoration = const UpdatifyPostDecoration(),
  Widget Function(BuildContext, UpdatifyPost)? itemBuilder,
  WidgetBuilder? dividerBuilder,
  ScrollController? controller,
  bool reverse = false,
  ScrollPhysics? physics,
  Color? backgroundColor,
  double? elevation,
  Color? barrierColor,
  BorderRadiusGeometry? borderRadius,
  double heightFactor = 0.85,
  bool isScrollControlled = true,
  bool showDragHandle = false,
  bool useSafeArea = true,
  bool isDismissible = true,
  bool enableDrag = true,
  bool useRootNavigator = true,
  String? title,
  TextStyle? titleStyle,
  EdgeInsetsGeometry? titlePadding,
  Decoration? titleDecoration,
  bool showCloseButton = true,
  Color? closeButtonColor,
  ButtonStyle? closeButtonStyle,
  EdgeInsetsGeometry? contentPadding,
  UpdatifyService? service,
  bool enablePostViewTracking = true,
  UpdatifyVoteBuilder? voteBuilder,
}) {
  final shape = RoundedRectangleBorder(
    borderRadius:
        borderRadius ?? const BorderRadius.vertical(top: Radius.circular(16)),
  );
  Widget sheetBuilder(BuildContext context) {
    String? serverTitle;
    return MaterialLocalizationsFallback(
      child: StatefulBuilder(
        builder: (context, setState) => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * heightFactor,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: titlePadding ??
                    EdgeInsets.fromLTRB(16, 8, showCloseButton ? 8 : 16, 0),
                decoration: titleDecoration ??
                    BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                child: Row(
                  spacing: 4,
                  children: [
                    Expanded(
                      child: Text(
                        title ?? serverTitle ?? kDefaultUpdatifyTitle,
                        style: Theme.of(context).textTheme.titleLarge?.merge(
                              titleStyle,
                            ),
                      ),
                    ),
                    if (showCloseButton)
                      CloseButton(
                        color: closeButtonColor,
                        style: closeButtonStyle,
                      ),
                  ],
                ),
              ),
              Flexible(
                child: UpdatifyWidget(
                  projectId: projectId,
                  audiences: audiences,
                  service: service,
                  enablePostViewTracking: enablePostViewTracking,
                  voteBuilder: voteBuilder,
                  onConfig: (config) {
                    if (title == null && config.widgetTitle != serverTitle) {
                      setState(() => serverTitle = config.widgetTitle);
                    }
                  },
                  itemDecoration: itemDecoration,
                  itemBuilder: itemBuilder,
                  dividerBuilder: dividerBuilder,
                  controller: controller,
                  reverse: reverse,
                  physics: physics,
                  padding: contentPadding ?? const EdgeInsets.only(bottom: 16),
                  poweredByAlignment: MainAxisAlignment.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // The sheet Flutter builds around this content resolves MaterialLocalizations
  // from its own ancestors, which the content wrapper cannot reach. The route is
  // built under the navigator, so that context decides: when it cannot resolve
  // Flutter's, push a route that scopes them above the sheet.
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  if (MaterialLocalizationsFallback.isAvailable(navigator.context)) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: isScrollControlled,
      showDragHandle: showDragHandle,
      useSafeArea: useSafeArea,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      useRootNavigator: useRootNavigator,
      backgroundColor: backgroundColor,
      elevation: elevation,
      barrierColor: barrierColor,
      shape: shape,
      builder: sheetBuilder,
    );
  }
  const fallbackLocalizations = DefaultMaterialLocalizations();
  return navigator.push(
    LocalizedModalBottomSheetRoute<void>(
      builder: sheetBuilder,
      capturedThemes:
          InheritedTheme.capture(from: context, to: navigator.context),
      isScrollControlled: isScrollControlled,
      barrierLabel: fallbackLocalizations.scrimLabel,
      barrierOnTapHint: fallbackLocalizations
          .scrimOnTapHint(fallbackLocalizations.bottomSheetLabel),
      backgroundColor: backgroundColor,
      elevation: elevation,
      shape: shape,
      modalBarrierColor:
          barrierColor ?? Theme.of(context).bottomSheetTheme.modalBarrierColor,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      useSafeArea: useSafeArea,
    ),
  );
}

/// A widget that fetches and displays a list of Updatify posts from the remote API.
///
/// This widget builds a list view of posts and supports custom decoration,
/// custom item builders, and scrolling configuration.
class UpdatifyWidget extends StatefulWidget {
  /// Creates an [UpdatifyWidget].
  ///
  /// The [projectId] parameter is required.
  const UpdatifyWidget({
    required this.projectId,
    this.audiences,
    this.itemDecoration = const UpdatifyPostDecoration(),
    this.itemBuilder,
    this.dividerBuilder,
    this.controller,
    this.reverse = false,
    this.physics,
    this.shrinkWrap = false,
    this.padding,
    this.service,
    this.enablePostViewTracking = true,
    this.voteBuilder,
    this.onConfig,
    this.poweredByAlignment = MainAxisAlignment.end,
    super.key,
  });

  /// The unique identifier of the Updatify project.
  final String projectId;

  /// Audience slugs or ids to filter by.
  ///
  /// Only updates aimed at these audiences, plus updates meant for everyone,
  /// are shown. When `null` or empty, every update is shown. An audience the
  /// project does not define matches nothing, leaving only the updates meant
  /// for everyone.
  final List<String>? audiences;

  /// Optional service used to fetch posts.
  ///
  /// When omitted, the widget creates and owns its own [UpdatifyService].
  /// Supply one to customize networking or to inject a mock in tests.
  final UpdatifyService? service;

  /// Decoration configuration for each post.
  final UpdatifyPostDecoration itemDecoration;

  /// Optional custom builder to create a widget for each post.
  final Widget Function(BuildContext, UpdatifyPost)? itemBuilder;

  /// Optional builder for the divider between posts.
  final WidgetBuilder? dividerBuilder;

  /// Optional controller for the list view scrolling.
  final ScrollController? controller;

  /// If true, the list is displayed in reverse order.
  final bool reverse;

  /// Optional scroll physics for the list view.
  final ScrollPhysics? physics;

  /// If true, the list will size itself to its contents.
  final bool shrinkWrap;

  /// Optional padding to apply around the list view.
  final EdgeInsetsGeometry? padding;

  /// Whether to report an anonymous view to the Updatify API the first time
  /// each post scrolls into view.
  ///
  /// Defaults to `true`. Set to `false` to disable view tracking entirely.
  final bool enablePostViewTracking;

  /// Optional custom builder for a post's vote control.
  ///
  /// Receives the viewer's current vote and an `onVote` callback that casts a
  /// vote (calling it with the already-active [VoteType] clears it). When
  /// omitted, a default thumbs up/down control is shown. Whether voting appears
  /// at all is governed by the project's dashboard setting
  /// ([UpdatifyConfig.votingEnabled]), not the client.
  final UpdatifyVoteBuilder? voteBuilder;

  /// Called once the project [UpdatifyConfig] (voting toggle, widget title)
  /// has been fetched alongside the posts.
  ///
  /// Lets a host react to server-driven settings - for example to render the
  /// server's [UpdatifyConfig.widgetTitle]. The bundled popups use this to fill
  /// in their title when the caller didn't pass one.
  final void Function(UpdatifyConfig config)? onConfig;

  /// Horizontal alignment of the "Powered by updatify.io" footer.
  ///
  /// Defaults to [MainAxisAlignment.end]. The bottom sheet centers it so the
  /// link is not clipped by rounded device corners.
  final MainAxisAlignment poweredByAlignment;

  @override
  State<UpdatifyWidget> createState() => _UpdatifyWidgetState();
}

class _UpdatifyWidgetState extends State<UpdatifyWidget> {
  late Future<UpdatifyUpdates> _updatesFuture;
  late UpdatifyService _service;

  /// The project config from the last successful fetch. `null` until loaded;
  /// callers should treat that as "use defaults".
  UpdatifyConfig? _config;

  /// Preferences key under which the anonymous tracking id is persisted.
  static const _trackingIdKey = 'updatify.tracking_target_id';

  /// A stable, anonymous identifier used as the tracking target when reporting
  /// views. Resolved once and reused.
  ///
  /// Stored in [SharedPreferences] (not the keychain) so it never triggers a
  /// system password prompt; a fresh id is generated on first use.
  late final Future<String> _trackingTargetId = _resolveTrackingTargetId();

  Future<String> _resolveTrackingTargetId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_trackingIdKey);
    if (existing != null) return existing;
    final generated = const Uuid().v4();
    await prefs.setString(_trackingIdKey, generated);
    return generated;
  }

  /// IDs of posts whose views have already been reported, so each post is only
  /// tracked once per widget lifetime.
  final _trackedIds = <String>{};

  /// This device's active vote per update id. Seeded from local storage on
  /// open and kept in sync as the viewer votes; the server remains the source
  /// of truth.
  final Map<String, VoteType> _votes = {};

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? UpdatifyService();
    _updatesFuture = _loadUpdates();
    _saveLastOpened();
    _loadVotes();
  }

  /// Loads this device's previously cast votes so the controls reflect them
  /// when the popup opens. Best-effort: a storage failure just leaves votes
  /// unset.
  Future<void> _loadVotes() async {
    try {
      final stored = await UpdatifyPrefs.votes(widget.projectId);
      if (mounted && stored.isNotEmpty) {
        setState(() => _votes.addAll(stored));
      }
    } catch (_) {}
  }

  /// Casts [type] on [post] for this device.
  ///
  /// Voting toggles: repeating the active vote clears it, switching replaces
  /// it. The UI updates optimistically, then reconciles with the reaction the
  /// server reports (and persists it locally); a failure reverts the change.
  Future<void> _onVote(UpdatifyPost post, VoteType type) async {
    final previous = _votes[post.id];
    final optimistic = previous == type ? null : type;
    setState(() => _applyVote(post.id, optimistic));
    try {
      final trackingTargetId = await _trackingTargetId;
      final recorded = await _service.vote(
        projectId: widget.projectId,
        updateId: post.id,
        trackingTargetId: trackingTargetId,
        reaction: type,
      );
      if (mounted) setState(() => _applyVote(post.id, recorded));
      await UpdatifyPrefs.setVote(widget.projectId, post.id, recorded);
    } catch (_) {
      // Revert to the pre-tap state on any failure.
      if (mounted) setState(() => _applyVote(post.id, previous));
    }
  }

  /// Sets or clears the in-memory vote for [updateId]. Call inside [setState].
  void _applyVote(String updateId, VoteType? vote) {
    if (vote == null) {
      _votes.remove(updateId);
    } else {
      _votes[updateId] = vote;
    }
  }

  Future<void> _saveLastOpened() async {
    try {
      await UpdatifyPrefs.setLastOpenedNow(widget.projectId);
    } catch (_) {}
  }

  /// Reports that [post] was viewed, at most once per post.
  ///
  /// View tracking is best-effort: any failure (network, or an unavailable
  /// device-id plugin) is swallowed so it never disrupts the UI.
  Future<void> _trackView(UpdatifyPost post) async {
    if (!widget.enablePostViewTracking) return;
    if (!_trackedIds.add(post.id)) return;
    try {
      final trackingTargetId = await _trackingTargetId;
      await _service.trackUpdateView(
        projectId: widget.projectId,
        updateId: post.id,
        trackingTargetId: trackingTargetId,
      );
    } catch (_) {
      // Best-effort; allow a retry on a later appearance.
      _trackedIds.remove(post.id);
    }
  }

  @override
  void didUpdateWidget(UpdatifyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      if (oldWidget.service == null) _service.dispose();
      _service = widget.service ?? UpdatifyService();
      _updatesFuture = _loadUpdates();
    } else if (oldWidget.projectId != widget.projectId ||
        !listEquals(oldWidget.audiences, widget.audiences)) {
      _updatesFuture = _loadUpdates();
    }
  }

  @override
  void dispose() {
    // Only dispose services we created; a caller-supplied one is theirs.
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  Future<UpdatifyUpdates> _loadUpdates() async {
    // Ensure `intl` locale data is available before posts render their dates,
    // otherwise `DateFormat` throws `LocaleDataException` under non-en_US
    // locales when the host app hasn't initialized formatting itself.
    await initializeDateFormatting();
    final updates = await _service.fetchUpdates(
      widget.projectId,
      audiences: widget.audiences,
    );
    // Surface the config outside build (the future is still resolving here, so
    // setState is safe) so voting honors the server toggle and hosts - the
    // bundled popups included - can react to it.
    if (mounted) {
      setState(() => _config = updates.config);
      widget.onConfig?.call(updates.config);
    }
    // Showing the posts counts as having seen them, whichever path opened this
    // widget, so the launch popup does not repeat what the viewer just read.
    _saveLastSeenUpdate(updates.posts);
    return updates;
  }

  Future<void> _saveLastSeenUpdate(List<UpdatifyPost> posts) async {
    final newest = posts.newest;
    if (newest == null) return;
    try {
      await UpdatifyPrefs.setLastSeenUpdateId(widget.projectId, newest.id);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final list = _buildList(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.shrinkWrap ? list : Expanded(child: list),
        _PoweredByUpdatify(alignment: widget.poweredByAlignment),
      ],
    );
  }

  Widget _buildList(BuildContext context) {
    return FutureBuilder<UpdatifyUpdates>(
      future: _updatesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(child: Text('Failed to load updates'));
        }
        final items = snapshot.data!.posts;
        return ListView.separated(
          controller: widget.controller,
          itemBuilder: (context, index) {
            final post = items[index];
            return VisibilityDetector(
              key: ValueKey(post.id),
              onVisibilityChanged: (info) {
                if (info.visibleFraction < 0.5) return;
                _trackView(post);
              },
              child: widget.itemBuilder?.call(context, post) ??
                  _PostWidget(
                    post,
                    decoration: widget.itemDecoration,
                    voteControl: _buildVoteControl(context, post),
                  ),
            );
          },
          separatorBuilder: (context, _) {
            return widget.dividerBuilder?.call(context) ?? const Divider();
          },
          itemCount: items.length,
          reverse: widget.reverse,
          physics: widget.physics,
          shrinkWrap: widget.shrinkWrap,
          padding: widget.padding,
        );
      },
    );
  }

  /// Builds the vote control for [post], or `null` when voting is disabled.
  ///
  /// Uses [UpdatifyWidget.voteBuilder] when supplied, otherwise the default
  /// thumbs up/down control. The `onVote` callback hides all toggle,
  /// networking, and persistence logic.
  Widget? _buildVoteControl(BuildContext context, UpdatifyPost post) {
    // Voting is governed entirely by the project's dashboard setting. A missing
    // config defaults to enabled, so it appears until the server says otherwise.
    if (!(_config?.votingEnabled ?? true)) return null;
    final current = _votes[post.id];
    void onVote(VoteType type) => _onVote(post, type);
    return widget.voteBuilder?.call(context, current, onVote) ??
        _VoteBar(currentVote: current, onVote: onVote);
  }
}

class _PostWidget extends StatelessWidget {
  const _PostWidget(
    this.post, {
    required this.decoration,
    this.voteControl,
  });

  final UpdatifyPost post;
  final UpdatifyPostDecoration decoration;

  /// The vote control rendered beneath the post, or `null` when voting is off.
  final Widget? voteControl;

  @override
  Widget build(BuildContext context) {
    final bodyTextStyle =
        const TextStyle(fontSize: 14).merge(decoration.bodyStyle);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // HEADER
        DecoratedBox(
          decoration: decoration.headerDecoration ?? const BoxDecoration(),
          child: Padding(
            padding: decoration.headerPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              verticalDirection: decoration.headerVerticalDirection,
              spacing: decoration.headerVerticalSpacing,
              children: [
                // CHIP AND HEADING TEXT
                DefaultTextStyle(
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ).merge(decoration.headerStyle),
                  child: _buildHeader(context),
                ),
                // TITLE
                Text(
                  post.title,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ).merge(decoration.titleStyle),
                  textAlign: decoration.titleAlign,
                ),
              ],
            ),
          ),
        ),
        // IMAGE
        if (post.imageUrl != null)
          Padding(
            padding: decoration.imagePadding,
            child: Image(
              image: CachedNetworkImageProvider(post.imageUrl!),
              fit: BoxFit.fitWidth,
              loadingBuilder: decoration.imageLoadingBuilder ?? _buildLoader,
              errorBuilder: decoration.imageErrorBuilder ?? _buildErrorWidget,
            ),
          ),
        // BODY CONTENT
        if (post.body != null)
          Padding(
            padding: decoration.bodyPadding,
            child: MarkdownRichText(
              MarkdownTextSpan(
                text: _prepareBody(post.body!),
              ),
              textAlign: decoration.bodyAlign,
              onLinkTap: _openLink,
              styleSheet: MarkdownStyleSheet(
                p: bodyTextStyle,
                h1: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                h2: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                h3: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                code: const TextStyle(fontFamily: 'monospace', fontSize: 13)
                    .copyWith(
                      backgroundColor:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                    )
                    .merge(decoration.codeStyle),
                codeblock: MarkdownCodeBlockStyle(
                  textStyle:
                      const TextStyle(fontFamily: 'monospace', fontSize: 13)
                          .merge(decoration.codeStyle),
                  // A non-null alignment makes the container expand to the full
                  // available width instead of shrinking to its content.
                  alignment: Alignment.centerLeft,
                  decoration: decoration.codeBlockDecoration ??
                      BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                ),
                blockquote: MarkdownBlockquoteStyle(
                  textStyle: bodyTextStyle.merge(decoration.blockquoteStyle),
                  padding: decoration.blockquotePadding,
                  decoration: decoration.blockquoteDecoration ??
                      BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                            width: 3,
                          ),
                        ),
                      ),
                ),
                horizontalRule: MarkdownHorizontalRuleStyle(
                  thickness: decoration.horizontalRuleThickness,
                  color: decoration.horizontalRuleColor,
                ),
                stylesExtension: const {
                  'u': TextStyle(decoration: TextDecoration.underline),
                },
              ),
            ),
          ),
        // VOTE CONTROL
        if (voteControl != null) voteControl!,
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final dateFormatter = decoration.dateFormatter ?? DateFormat.yMMMd().format;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = decoration.chipColors[post.type] ??
        kDefaultChipColors[post.type] ??
        const Color(0xFF1D4ED8);
    // On dark surfaces the base hues are too low-contrast, so lighten the text
    // and strengthen the background/border tint. In light mode the base color
    // reads well as-is with a faint tint.
    final chipTextColor =
        isDark ? Color.lerp(baseColor, Colors.white, 0.4)! : baseColor;
    final chipBackgroundColor =
        baseColor.withValues(alpha: isDark ? 0.22 : 0.04);
    final chipBorderColor = baseColor.withValues(alpha: isDark ? 0.5 : 0.16);
    final children = [
      DecoratedBox(
        decoration: decoration.chipDecoration ??
            BoxDecoration(
              color: chipBackgroundColor,
              border: Border.all(
                color: chipBorderColor,
              ),
              borderRadius: BorderRadius.circular(6),
            ),
        child: Padding(
          padding: decoration.chipPadding,
          child: Text(
            switch (post.type) {
              PostType.update => 'Update',
              PostType.announcement => 'Announcement',
              PostType.bugfix => 'Bug Fix',
              PostType.featureHighlight => 'Feature Highlight',
            },
            style: TextStyle(
              color: chipTextColor,
            ).merge(decoration.chipStyle),
          ),
        ),
      ),
      Expanded(
        child: Text(
          [
            dateFormatter.call(post.createdAt),
            if (post.author?.isNotEmpty ?? false) 'by ${post.author}',
          ].join(' '),
        ),
      ),
    ];
    return Row(
      spacing: decoration.headerHorizontalSpacing,
      children: switch (decoration.chipPosition) {
        ChipPosition.leading => children,
        ChipPosition.trailing => children.reversed.toList(),
      },
    );
  }

  /// Matches block-level closing tags after which content should break onto a
  /// new line.
  static final _blockCloseTag = RegExp(
    r'</(?:p|h[1-6]|ul|ol|li|blockquote|pre|div)>',
    caseSensitive: false,
  );

  /// Matches the opening tag of a page-cut marker, capturing its tag name.
  ///
  /// The tag name is restricted to characters that are inert inside a regular
  /// expression, since [_elementEnd] interpolates it into one.
  static final _pageCutOpenTag = RegExp(
    '''<([a-zA-Z][a-zA-Z0-9-]*)[^>]*\\bdata-page-cut\\s*=\\s*("true"|'true'|true)[^>]*>''',
    caseSensitive: false,
  );

  /// HTML elements that never have a closing tag.
  static const _voidElements = {
    'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', //
    'link', 'meta', 'source', 'track', 'wbr',
  };

  /// Removes every `data-page-cut="true"` element, nested content included.
  ///
  /// The editor marks a fold with such an element, wrapping a dashed rule and
  /// the literal caption "Page Cut - Content below will be hidden on index
  /// page". That is authoring chrome for the web index page, and the widget
  /// always renders the full body, so the whole subtree is dropped.
  static String _stripPageCuts(String body) {
    var result = body;
    for (var open = _pageCutOpenTag.firstMatch(result);
        open != null;
        open = _pageCutOpenTag.firstMatch(result)) {
      result = result.replaceRange(
        open.start,
        _elementEnd(result, open.group(1)!, open.end, open.group(0)!),
        '',
      );
    }
    return result;
  }

  /// Returns the offset just past the tag that closes an element named [name]
  /// opened at [openTag] and ending at [start], skipping nested elements of the
  /// same name.
  ///
  /// Self-closing and void elements end with their opening tag. Unbalanced
  /// markup ends at [start] rather than swallowing the rest of [body].
  static int _elementEnd(
    String body,
    String name,
    int start,
    String openTag,
  ) {
    if (openTag.endsWith('/>') || _voidElements.contains(name.toLowerCase())) {
      return start;
    }
    final tag = RegExp('<(/?)$name\\b[^>]*>', caseSensitive: false);
    var depth = 1;
    for (final match in tag.allMatches(body, start)) {
      depth += (match[1] == '/') ? -1 : 1;
      if (depth == 0) return match.end;
    }
    return start;
  }

  /// Prepares a post body for [MarkdownRichText].
  ///
  /// Page-cut markers are stripped first. Rich-text-editor HTML then arrives as
  /// a single line, and the renderer only breaks lines on explicit separators.
  /// For HTML bodies we insert a newline after each block-level closing tag so
  /// headings and paragraphs land on their own lines; newlines inside list items
  /// are ignored by the renderer, so lists are unaffected. Plain-text bodies
  /// keep their explicit newlines.
  static String _prepareBody(String body) {
    final stripped = _stripPageCuts(body);
    if (_blockCloseTag.hasMatch(stripped)) {
      return stripped.replaceAllMapped(_blockCloseTag, (m) => '${m[0]}\n');
    }
    return stripped.replaceAll('\n', '<br/>');
  }

  Future<void> _openLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildLoader(
    BuildContext context,
    Widget child,
    ImageChunkEvent? loadingProgress,
  ) {
    if (loadingProgress == null) return child;
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildErrorWidget(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    debugPrintStack(stackTrace: stackTrace, label: error.toString());
    return const Placeholder();
  }
}

/// The default vote control: theme-styled thumbs up/down buttons that
/// highlight the viewer's active choice.
class _VoteBar extends StatelessWidget {
  const _VoteBar({required this.currentVote, required this.onVote});

  final VoteType? currentVote;
  final void Function(VoteType vote) onVote;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget button(VoteType type, IconData active, IconData inactive) {
      final selected = currentVote == type;
      return IconButton(
        onPressed: () => onVote(type),
        iconSize: 20,
        visualDensity: VisualDensity.compact,
        color: selected ? scheme.primary : scheme.onSurfaceVariant,
        tooltip: type == VoteType.up ? 'Upvote' : 'Downvote',
        icon: Icon(selected ? active : inactive),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          button(VoteType.up, Icons.thumb_up, Icons.thumb_up_outlined),
          button(VoteType.down, Icons.thumb_down, Icons.thumb_down_outlined),
        ],
      ),
    );
  }
}

class _PoweredByUpdatify extends StatelessWidget {
  const _PoweredByUpdatify({this.alignment = MainAxisAlignment.end});

  final MainAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 11,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        4 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Row(
        mainAxisAlignment: alignment,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text('Powered by ', style: style),
          GestureDetector(
            onTap: () => launchUrl(
              Uri.parse('https://updatify.io'),
              mode: LaunchMode.externalApplication,
            ),
            child: Text(
              'updatify.io',
              style: style.copyWith(decoration: TextDecoration.underline),
            ),
          ),
        ],
      ),
    );
  }
}
