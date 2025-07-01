import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:markdown_rich_text/markdown_rich_text.dart';
import 'package:updatify_flutter/src/models/updatify_post.dart';
import 'package:updatify_flutter/src/styles/updatify_post_decoration.dart';
import 'package:visibility_detector/visibility_detector.dart';

export 'package:updatify_flutter/src/models/updatify_post.dart';
export 'package:updatify_flutter/src/styles/updatify_post_decoration.dart';

class UpdatifyWidget extends StatelessWidget {
  const UpdatifyWidget({
    required this.items,
    this.itemDecoration = const UpdatifyPostDecoration(),
    this.itemBuilder,
    this.dividerBuilder,
    this.controller,
    this.reverse = false,
    this.physics,
    this.shrinkWrap = false,
    this.padding,
    super.key,
  });

  final List<UpdatifyPost> items;
  final UpdatifyPostDecoration itemDecoration;
  final Widget Function(BuildContext, UpdatifyPost)? itemBuilder;
  final WidgetBuilder? dividerBuilder;
  final ScrollController? controller;
  final bool reverse;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final EdgeInsetsGeometry? padding;

  static final _visibilitySet = <String>{};

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      controller: controller,
      itemBuilder: (context, index) {
        final post = items[index];
        return VisibilityDetector(
          key: ValueKey(post.id),
          onVisibilityChanged: (info) {
            if (info.visibleFraction < 0.5) return;
            if (_visibilitySet.add(post.id)) print(post.id);
          },
          child: itemBuilder?.call(context, post) ??
              _PostWidget(post, decoration: itemDecoration),
        );
      },
      separatorBuilder: (context, _) {
        return dividerBuilder?.call(context) ?? const Divider();
      },
      itemCount: items.length,
      reverse: reverse,
      physics: physics,
      shrinkWrap: shrinkWrap,
      padding: padding,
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
            child: Image.network(
              post.imageUrl!,
              fit: BoxFit.fitWidth,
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

  Widget _buildErrorWidget(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    debugPrintStack(stackTrace: stackTrace, label: error.toString());
    return const Placeholder();
  }
}
