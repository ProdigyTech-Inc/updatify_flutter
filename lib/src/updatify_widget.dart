import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:intl/intl.dart' show DateFormat;
import 'package:markdown_rich_text/markdown_rich_text.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:updatify_flutter/src/models/updatify_post.dart';
import 'package:updatify_flutter/src/styles/updatify_post_decoration.dart';
import 'package:updatify_flutter/src/updatify_service.dart';
import 'package:visibility_detector/visibility_detector.dart';

export 'package:updatify_flutter/src/models/updatify_post.dart';
export 'package:updatify_flutter/src/styles/updatify_post_decoration.dart';
export 'package:updatify_flutter/src/updatify_service.dart';

/// Displays a dialog containing a list of Updatify posts fetched from the API.
///
/// This function opens a Dialog that shows an UpdatifyWidget,
/// providing customization for appearance and behavior through a variety of parameters.
///
/// Parameters:
///   - [projectId]: The unique identifier of the Updatify project.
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
Future<void> showUpdatifyDialog(
  BuildContext context, {
  required String projectId,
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
}) {
  return showDialog(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor,
    barrierLabel: barrierLabel,
    builder: (context) => AlertDialog(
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
                title ?? 'Your recent updates',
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
          service: service,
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
    this.itemDecoration = const UpdatifyPostDecoration(),
    this.itemBuilder,
    this.dividerBuilder,
    this.controller,
    this.reverse = false,
    this.physics,
    this.shrinkWrap = false,
    this.padding,
    this.service,
    super.key,
  });

  /// The unique identifier of the Updatify project.
  final String projectId;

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

  @override
  State<UpdatifyWidget> createState() => _UpdatifyWidgetState();
}

class _UpdatifyWidgetState extends State<UpdatifyWidget> {
  late Future<List<UpdatifyPost>> _postsFuture;
  late UpdatifyService _service;

  static final _visibilitySet = <String>{};

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? UpdatifyService();
    _postsFuture = _loadPosts();
  }

  @override
  void didUpdateWidget(UpdatifyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      if (oldWidget.service == null) _service.dispose();
      _service = widget.service ?? UpdatifyService();
      _postsFuture = _loadPosts();
    } else if (oldWidget.projectId != widget.projectId) {
      _postsFuture = _loadPosts();
    }
  }

  @override
  void dispose() {
    // Only dispose services we created; a caller-supplied one is theirs.
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  Future<List<UpdatifyPost>> _loadPosts() async {
    // Ensure `intl` locale data is available before posts render their dates,
    // otherwise `DateFormat` throws `LocaleDataException` under non-en_US
    // locales when the host app hasn't initialized formatting itself.
    await initializeDateFormatting();
    return _service.fetchPosts(widget.projectId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<UpdatifyPost>>(
      future: _postsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(child: Text('Failed to load updates'));
        }
        final items = snapshot.data!;
        return ListView.separated(
          controller: widget.controller,
          itemBuilder: (context, index) {
            final post = items[index];
            return VisibilityDetector(
              key: ValueKey(post.id),
              onVisibilityChanged: (info) {
                if (info.visibleFraction < 0.5) return;
                _visibilitySet.add(post.id);
              },
              child: widget.itemBuilder?.call(context, post) ??
                  _PostWidget(post, decoration: widget.itemDecoration),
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
}

class _PostWidget extends StatelessWidget {
  const _PostWidget(
    this.post, {
    required this.decoration,
  });

  final UpdatifyPost post;
  final UpdatifyPostDecoration decoration;

  @override
  Widget build(BuildContext context) {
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
                    color: Colors.blueGrey.shade700,
                  ).merge(decoration.headerStyle),
                  child: _buildHeader(),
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
                text: post.body!.replaceAll('\n', '<br/>'),
              ),
              textAlign: decoration.bodyAlign,
              onLinkTap: _openLink,
              styleSheet: MarkdownStyleSheet(
                p: const TextStyle(fontSize: 14).merge(decoration.bodyStyle),
                h1: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                h2: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                h3: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                stylesExtension: const {
                  'u': TextStyle(decoration: TextDecoration.underline),
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHeader() {
    final dateFormatter = decoration.dateFormatter ?? DateFormat.yMMMd().format;
    final chipColor = switch (post.type) {
      PostType.bugfix => const Color(0xFFEF4444),
      PostType.update => const Color(0xFF1D4ED8),
    };
    final children = [
      DecoratedBox(
        decoration: decoration.chipDecoration ??
            BoxDecoration(
              color: chipColor.withValues(alpha: 0.04),
              border: Border.all(
                color: chipColor.withValues(alpha: 0.16),
              ),
              borderRadius: BorderRadius.circular(6),
            ),
        child: Padding(
          padding: decoration.chipPadding,
          child: Text(
            switch (post.type) {
              PostType.bugfix => 'Bug Fix',
              PostType.update => 'Update',
            },
            style: TextStyle(
              color: chipColor,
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
