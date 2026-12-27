import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup_content.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// What a chart says about one place: its name, and the number of each series.
@immutable
class ReadoutText {
  /// Creates what there is to read.
  const ReadoutText({this.mark, this.title, required this.rows});

  /// The mark of its series, if all numbers belong to the same one of several.
  final Style? mark;

  /// The name of the place.
  final String? title;

  /// The numbers. If there are several, each one has the name of its series,
  /// and the same mark as in the legend.
  final List<({Style? mark, String value, String? name})> rows;
}

/// The box with the numbers of the place in a chart that somebody points at. It
/// fades in there, and moves along.
class ChartReadout extends StatefulWidget {
  /// Creates a box that is only there if there is a [text].
  const ChartReadout({
    super.key,
    required this.looks,
    required this.at,
    required this.space,
    this.gap = 12,
    required this.text,
  });

  /// What the chart looks like.
  final ChartLooks looks;

  /// The place that it is beside, from the start and from the bottom, from 0 to
  /// 1. At the top, it stays there.
  final (double x, double y)? at;

  /// The space around all of these places.
  final EdgeInsetsDirectional space;

  /// The space between a place and the box.
  final double gap;

  /// What it says.
  final ReadoutText? text;

  @override
  State<ChartReadout> createState() => _ChartReadoutState();
}

class _ChartReadoutState extends State<ChartReadout> {
  /// What it says, or has said until it is gone.
  late ReadoutText? _text = widget.text;
  late (double, double)? _at = widget.at;

  bool get _isOpen => widget.text != null && widget.at != null;

  @override
  void didUpdateWidget(ChartReadout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isOpen) return;
    _text = widget.text;
    _at = widget.at;
  }

  @override
  Widget build(BuildContext context) {
    final text = _text;
    if ((text, _at) case (final text?, (final start, final y))) {
      final look = widget.looks.readout;
      final direction = Directionality.of(context);
      final x = direction == TextDirection.rtl ? 1 - start : start;
      return IgnorePointer(
        child: Gliding(
          places: [x, y, x < 0.5 ? 1 : 0],
          padding: widget.space.resolve(direction),
          motion: look.motion,
          builder: (context, places) => CustomSingleChildLayout(
            delegate: _Beside(places, widget.gap),
            child: PopupContent(
              // It has the letters of the chart.
              style: DefaultTextStyle.of(context).style,
              child: MovingBox(
                style: look.copyWith(
                  hidden: closedLookIn(context, look.hidden),
                ),
                startsHidden: true,
                hidden: !_isOpen,
                onEnd: () {
                  if (!_isOpen) setState(() => _text = null);
                },
                // It keeps its size while the box is still lower than that.
                child: SingleChildScrollView(
                  primary: false,
                  physics: const NeverScrollableScrollPhysics(),
                  child: _Text(
                    text: text,
                    base: widget.looks.base.inside(look),
                    look: look,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return const SizedBox();
  }
}

/// Puts the box at one side of its place, but never outside of the chart.
class _Beside extends SingleChildLayoutDelegate {
  _Beside(this.places, this.gap) : super(relayout: places);

  /// The place from the left and from the bottom, and whether the box is behind
  /// it (1) or before it (0).
  final Glide places;

  /// The space between both.
  final double gap;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      // It can be higher than a very small chart.
      BoxConstraints(maxWidth: constraints.maxWidth);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final Glide(values: [x, y, side], :padding) = places;
    final chart = padding.deflateRect(Offset.zero & size);
    final Size(:width, :height) = childSize;
    double inside(double place, double most) =>
        place.clamp(0, most < 0 ? 0 : most).toDouble();
    return Offset(
      inside(
        chart.left + x * chart.width - gap - width + side * (width + 2 * gap),
        size.width - width,
      ),
      inside(
        chart.bottom - y * chart.height - height / 2,
        size.height - height,
      ),
    );
  }

  /// The place may have changed without telling it.
  @override
  bool shouldRelayout(_Beside oldDelegate) => true;
}

class _Text extends StatelessWidget {
  const _Text({required this.text, required this.base, required this.look});

  final ReadoutText text;
  final BaseLook base;
  final Style look;

  @override
  Widget build(BuildContext context) {
    final quiet = TextStyle(
      color: base.on(look, base.tint(0.72)),
      fontSize: (look.textStyle?.fontSize ?? 13) * 0.92,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        if (text.title case final title?)
          _row(text.mark, Text(title, style: quiet)),
        for (final (:mark, :value, :name) in text.rows)
          _row(
            mark,
            Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Large letters in a narrow chart. Nobody could read only half
                // of a number.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (name != null) Text(name, style: quiet),
              ],
            ),
          ),
      ],
    );
  }

  static Widget _row(Style? mark, Widget text) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      if (mark != null) Part(look: mark),
      Flexible(child: text),
    ],
  );
}
