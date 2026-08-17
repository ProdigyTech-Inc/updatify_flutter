import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/updatify_post.dart';

typedef DateStringFormatter = String Function(DateTime);

/// Default base color for each [PostType]'s chip.
///
/// The color is used both for the chip's text and, tinted, for its background
/// and border.
const Map<PostType, Color> kDefaultChipColors = {
  PostType.update: Color(0xFF2563EB), // blue
  PostType.announcement: Color(0xFF16A34A), // green
  PostType.bugfix: Color(0xFFCA8A04), // yellow
  PostType.featureHighlight: Color(0xFF0D9488), // teal
};

/// Enum representing the position of a chip in the UI.
enum ChipPosition {
  /// The chip is positioned at the beginning of the layout.
  leading,

  /// The chip is positioned at the end of the layout.
  trailing,
}

/// A class that holds decoration styling for an Updatify post.
class UpdatifyPostDecoration {
  /// Creates an instance of [UpdatifyPostDecoration].
  ///
  /// Optional parameters can be provided to customize header, title, image, body, and chip styling.
  const UpdatifyPostDecoration({
    this.headerStyle,
    this.headerDecoration,
    this.headerPadding = const EdgeInsets.symmetric(
      vertical: 8,
      horizontal: 16,
    ),
    this.headerVerticalDirection = VerticalDirection.down,
    this.headerHorizontalSpacing = 8,
    this.headerVerticalSpacing = 8,
    this.titleStyle,
    this.titleAlign = TextAlign.start,
    this.imagePadding = EdgeInsets.zero,
    this.imageLoadingBuilder,
    this.imageErrorBuilder,
    this.bodyStyle,
    this.bodyAlign = TextAlign.start,
    this.bodyPadding = const EdgeInsets.symmetric(
      vertical: 8,
      horizontal: 16,
    ),
    this.codeStyle,
    this.codeBlockDecoration,
    this.blockquoteStyle,
    this.blockquoteDecoration,
    this.blockquotePadding = const EdgeInsets.fromLTRB(12, 4, 8, 4),
    this.horizontalRuleThickness = 1,
    this.horizontalRuleColor,
    this.dateFormatter,
    this.chipStyle,
    this.chipDecoration,
    this.chipPadding = const EdgeInsets.symmetric(
      vertical: 4,
      horizontal: 8,
    ),
    this.chipPosition = ChipPosition.leading,
    this.chipColors = kDefaultChipColors,
  });

  /// The text style for the header.
  final TextStyle? headerStyle;

  /// The decoration for the header.
  final Decoration? headerDecoration;

  /// The padding for the header.
  final EdgeInsetsGeometry headerPadding;

  /// The vertical direction for the header layout.
  final VerticalDirection headerVerticalDirection;

  /// The horizontal spacing between header elements.
  final double headerHorizontalSpacing;

  /// The vertical spacing between header elements.
  final double headerVerticalSpacing;

  /// The text style for the title.
  final TextStyle? titleStyle;

  /// The alignment of the title text.
  final TextAlign titleAlign;

  /// The padding for the image.
  final EdgeInsetsGeometry imagePadding;

  /// The builder for image loading.
  final ImageLoadingBuilder? imageLoadingBuilder;

  /// The builder for handling image errors.
  final ImageErrorWidgetBuilder? imageErrorBuilder;

  /// The text style for the body.
  final TextStyle? bodyStyle;

  /// The alignment of the body text.
  final TextAlign bodyAlign;

  /// The padding for the body.
  final EdgeInsetsGeometry bodyPadding;

  /// The text style for inline code and code blocks.
  ///
  /// Merged onto a monospace default. Applies to both `` `inline` `` code and
  /// fenced/indented code blocks.
  final TextStyle? codeStyle;

  /// The decoration for the code block container.
  ///
  /// Defaults to a rounded, theme-tinted surface.
  final Decoration? codeBlockDecoration;

  /// The text style for blockquote content.
  ///
  /// Merged onto the body style. Note that quoted paragraphs still carry the
  /// paragraph style, so any property set by [bodyStyle] (and the 14px default
  /// font size) wins over the same property here; use this for properties the
  /// body style leaves unset.
  final TextStyle? blockquoteStyle;

  /// The decoration for the blockquote container.
  ///
  /// Defaults to a theme-tinted bar along the leading edge.
  final Decoration? blockquoteDecoration;

  /// The padding inside the blockquote container.
  final EdgeInsets blockquotePadding;

  /// The thickness of a horizontal rule (`---`).
  final double horizontalRuleThickness;

  /// The color of a horizontal rule (`---`).
  ///
  /// Defaults to the theme's divider color.
  final Color? horizontalRuleColor;

  /// Formatter for converting DateTime objects to Strings.
  final DateStringFormatter? dateFormatter;

  /// The text style for the chip.
  final TextStyle? chipStyle;

  /// The decoration for the chip.
  final Decoration? chipDecoration;

  /// The padding for the chip.
  final EdgeInsetsGeometry chipPadding;

  /// The position of the chip (leading or trailing).
  final ChipPosition chipPosition;

  /// The base color of the chip for each [PostType].
  ///
  /// Used for the chip's text and, tinted, for its background and border. On
  /// dark surfaces the text is lightened and the tint strengthened for
  /// contrast. A type absent from the map falls back to the
  /// [kDefaultChipColors] value. Overridden by [chipStyle] (text) and
  /// [chipDecoration] (background/border) when those are provided.
  final Map<PostType, Color> chipColors;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UpdatifyPostDecoration &&
        other.headerStyle == headerStyle &&
        other.headerDecoration == headerDecoration &&
        other.headerPadding == headerPadding &&
        other.headerVerticalDirection == headerVerticalDirection &&
        other.headerHorizontalSpacing == headerHorizontalSpacing &&
        other.headerVerticalSpacing == headerVerticalSpacing &&
        other.titleStyle == titleStyle &&
        other.titleAlign == titleAlign &&
        other.imagePadding == imagePadding &&
        other.imageLoadingBuilder == imageLoadingBuilder &&
        other.imageErrorBuilder == imageErrorBuilder &&
        other.bodyStyle == bodyStyle &&
        other.bodyAlign == bodyAlign &&
        other.bodyPadding == bodyPadding &&
        other.codeStyle == codeStyle &&
        other.codeBlockDecoration == codeBlockDecoration &&
        other.blockquoteStyle == blockquoteStyle &&
        other.blockquoteDecoration == blockquoteDecoration &&
        other.blockquotePadding == blockquotePadding &&
        other.horizontalRuleThickness == horizontalRuleThickness &&
        other.horizontalRuleColor == horizontalRuleColor &&
        other.dateFormatter == dateFormatter &&
        other.chipStyle == chipStyle &&
        other.chipDecoration == chipDecoration &&
        other.chipPadding == chipPadding &&
        other.chipPosition == chipPosition &&
        mapEquals(other.chipColors, chipColors);
  }

  @override
  int get hashCode => Object.hashAll([
        headerStyle,
        headerDecoration,
        headerPadding,
        headerVerticalDirection,
        headerHorizontalSpacing,
        headerVerticalSpacing,
        titleStyle,
        titleAlign,
        imagePadding,
        imageLoadingBuilder,
        imageErrorBuilder,
        bodyStyle,
        bodyAlign,
        codeStyle,
        codeBlockDecoration,
        blockquoteStyle,
        blockquoteDecoration,
        blockquotePadding,
        horizontalRuleThickness,
        horizontalRuleColor,
        bodyPadding,
        dateFormatter,
        chipStyle,
        chipDecoration,
        chipPadding,
        chipPosition,
        Object.hashAllUnordered(
          chipColors.entries.map((e) => Object.hash(e.key, e.value)),
        ),
      ]);
}
