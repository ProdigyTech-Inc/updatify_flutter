import 'package:flutter/widgets.dart';

typedef DateStringFormatter = String Function(DateTime);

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
    this.dateFormatter,
    this.chipStyle,
    this.chipDecoration,
    this.chipPadding = const EdgeInsets.symmetric(
      vertical: 4,
      horizontal: 8,
    ),
    this.chipPosition = ChipPosition.leading,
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
        other.dateFormatter == dateFormatter &&
        other.chipStyle == chipStyle &&
        other.chipDecoration == chipDecoration &&
        other.chipPadding == chipPadding &&
        other.chipPosition == chipPosition;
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
        bodyPadding,
        dateFormatter,
        chipStyle,
        chipDecoration,
        chipPadding,
        chipPosition,
      ]);
}
