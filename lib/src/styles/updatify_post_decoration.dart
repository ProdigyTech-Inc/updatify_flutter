import 'package:flutter/widgets.dart';

typedef DateStringFormatter = String Function(DateTime);

enum ChipPosition {
  leading,
  trailing,
}

class UpdatifyPostDecoration {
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

  final TextStyle? headerStyle;
  final Decoration? headerDecoration;
  final EdgeInsetsGeometry headerPadding;
  final VerticalDirection headerVerticalDirection;
  final double headerHorizontalSpacing;
  final double headerVerticalSpacing;
  final TextStyle? titleStyle;
  final TextAlign titleAlign;
  final EdgeInsetsGeometry imagePadding;
  final ImageErrorWidgetBuilder? imageErrorBuilder;
  final TextStyle? bodyStyle;
  final TextAlign bodyAlign;
  final EdgeInsetsGeometry bodyPadding;
  final DateStringFormatter? dateFormatter;
  final TextStyle? chipStyle;
  final Decoration? chipDecoration;
  final EdgeInsetsGeometry chipPadding;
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
