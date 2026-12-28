import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// How large something is, and how far the baseline of its text is from its
/// top.
typedef Extent = ({Size size, double baseline});

/// The style of the texts around this [context], for whatever only has to know
/// how large they are. Their color can be another one.
///
/// While they fade to that, nothing has to be measured again in every frame.
TextStyle lettersOf(BuildContext context) {
  final last = RestingTextStyle.of(context);
  final now = context.getInheritedWidgetOfExactType<DefaultTextStyle>()?.style;
  // On its way, a style says something about everything.
  TextStyle full(TextStyle style) => style.copyWith(
    inherit: true,
    fontSize: style.fontSize ?? kDefaultFontSize,
    letterSpacing: style.letterSpacing ?? 0,
    wordSpacing: style.wordSpacing ?? 0,
  );
  return now == null ||
          full(now).compareTo(full(last)) != RenderComparison.layout
      ? last
      : DefaultTextStyle.of(context).style;
}

/// What a [Text] with this [style] looks like on this device, for whatever has
/// to measure it.
///
/// Somebody can want bold letters there, or more space between them.
TextStyle shownStyleOf(BuildContext context, TextStyle style) => style.copyWith(
  fontWeight: MediaQuery.boldTextOf(context) ? FontWeight.bold : null,
  height: MediaQuery.maybeLineHeightScaleFactorOverrideOf(context),
  letterSpacing: MediaQuery.maybeLetterSpacingOverrideOf(context),
  wordSpacing: MediaQuery.maybeWordSpacingOverrideOf(context),
);

/// How much space a [text] takes in a box with this [look].
///
/// If it doesn't fit into these [lines] without breaking a word, this is null.
/// The letters are as large as the device says, or as this [scaler] does.
Extent? textExtentOf(
  BuildContext context,
  String text,
  Style look, {
  double maxWidth = double.infinity,
  int lines = 1,
  TextScaler? scaler,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: shownStyleOf(context, lettersOf(context).merge(look.textStyle)),
    ),
    textDirection: Directionality.of(context),
    textScaler: scaler ?? MediaQuery.textScalerOf(context),
    maxLines: lines,
  )..layout(maxWidth: maxWidth);
  final fits =
      !painter.didExceedMaxLines && painter.minIntrinsicWidth <= maxWidth;
  final extent = (
    size: painter.size,
    baseline: painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
  );
  painter.dispose();
  return fits ? extent : null;
}

/// How wide a [text] with this [style] has to be so that no word breaks.
double widestWordOf(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: shownStyleOf(context, style)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final width = painter.minIntrinsicWidth.ceilToDouble();
  painter.dispose();
  return width;
}

/// How much space something with this [look] takes that somebody can tap, with
/// its [content] and its margin. It is at least as large as the [target].
Extent tapExtentOf(
  BuildContext context,
  Extent content,
  Style look, {
  required double target,
}) {
  final padding = paddingOf(context, look), margin = _marginOf(context, look);
  final Size(:width, :height) = padding.inflateSize(content.size);
  double length(double? fixed, double? least, double? most, double own) =>
      fixed ?? max(least ?? 0, min(most ?? double.infinity, own));
  final box = Size(
    length(look.width, look.minWidth, look.maxWidth, width),
    length(look.height, look.minHeight, look.maxHeight, height),
  );
  final size = Size(max(target, box.width), max(target, box.height));
  return (
    size: margin.inflateSize(size),
    // Everything is in the middle of what is around it.
    baseline:
        margin.top +
        (size.height - box.height) / 2 +
        padding.top +
        (box.height - height) / 2 +
        content.baseline,
  );
}

EdgeInsets _marginOf(BuildContext context, Style look) =>
    (look.margin ?? EdgeInsets.zero).resolve(Directionality.of(context));
