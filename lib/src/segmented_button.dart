import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/strip.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A few options beside each other, of which one is chosen.
///
/// ```dart
/// StyledSegmentedButton(
///   options: const {'day': Text('Day'), 'week': Text('Week')},
///   value: view,
///   onChanged: (view) => setState(() => this.view = view),
///   indicatorStyle: const Style(shape: StadiumBorder()),
/// )
/// ```
///
/// An indicator moves behind the chosen one. All options have the same size.
/// If the parent wants the button to be wider, they share the space.
///
/// With [StyledSegmentedButton.multiple], more than one can be chosen.
class StyledSegmentedButton<T extends Object> extends StatelessWidget {
  /// Creates a button of which one option is chosen.
  const StyledSegmentedButton({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.isOptionEnabled,
    this.direction = Axis.horizontal,
    this.style,
    this.segmentStyle,
    this.indicatorStyle,
    this.semanticLabel,
  }) : values = null,
       onValuesChanged = null;

  /// Creates a button of which any number of options can be chosen.
  ///
  /// Here, no indicator moves. Every chosen segment has one of its own.
  const StyledSegmentedButton.multiple({
    super.key,
    required this.options,
    required Set<T> this.values,
    required ValueChanged<Set<T>>? onChanged,
    this.isOptionEnabled,
    this.direction = Axis.horizontal,
    this.style,
    this.segmentStyle,
    this.indicatorStyle,
    this.semanticLabel,
  }) : value = null,
       onChanged = null,
       onValuesChanged = onChanged;

  /// The options, and what is in each segment, such as a [Text] or an [Icon].
  final Map<T, Widget> options;

  /// The chosen option. With null, none of them is.
  final T? value;

  /// Called when somebody chooses another option. Without it, the button is
  /// disabled.
  final ValueChanged<T>? onChanged;

  /// The chosen options, if there can be several.
  final Set<T>? values;

  /// Called with all chosen options, if there can be several.
  final ValueChanged<Set<T>>? onValuesChanged;

  /// Whether somebody can choose an option. Without it, that is always so.
  final bool Function(T option)? isOptionEnabled;

  /// Whether the segments are beside or below each other.
  final Axis direction;

  /// What the box around the segments looks like, on top of
  /// [StyledThemeData.segmentedButton].
  final Style? style;

  /// What each segment looks like, on top of [StyledThemeData.segment]. The
  /// chosen one is in the state [WidgetState.selected].
  final Style? segmentStyle;

  /// What is behind the chosen segment, on top of
  /// [StyledThemeData.segmentIndicator]. Its [Style.motion] says how it moves
  /// from one to the next.
  final Style? indicatorStyle;

  /// What a screen reader calls the whole button.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context), isMultiple = values != null;
    final keys = options.keys.toList();
    final chosen = values ?? {?value};
    final isDisabled = isMultiple ? onValuesChanged == null : onChanged == null;
    final states = {
      if (isDisabled) WidgetState.disabled,
      if (RawInputDecorator.isErrorOf(context)) WidgetState.error,
    };
    final box = lookOf(
      context,
      base: base,
      plain: Style(
        padding: const EdgeInsets.all(3),
        color: base.tint(0.09),
        shape: base.corners(1.125),
        motion: base.motion,
        error: Style(side: BorderSide(color: base.error, width: 1.5)),
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.segmentedButton,
      own: style,
      states: states,
    );
    final inBox = base.inside(box);
    final indicator = lookOf(
      context,
      base: inBox,
      plain: Style(
        color: inBox.raised,
        shape: base.corners(0.875),
        side: base.wantsContrast
            ? BorderSide(color: inBox.ink, width: 1.5)
            : null,
        shadows: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
        motion: base.slowMotion,
      ),
      part: (theme) => theme.segmentIndicator,
      own: indicatorStyle,
      states: states,
    );
    final onIndicator = inBox.inside(indicator);
    Widget indicatorBox({required bool isThere}) => StyledContainer.controlled(
      style: indicator,
      states: states,
      hidden: !isThere,
    );
    final index = value == null ? -1 : keys.indexOf(value!);

    return Place(
      look: box,
      child: Part(
        look: lookInside(box).merge(const Style(padding: EdgeInsets.zero)),
        states: states,
        child: RawSegmentedButton<T>(
          options: keys,
          selected: chosen,
          onSelectionChanged: isDisabled
              ? null
              : isMultiple
              ? onValuesChanged
              : (values) => onChanged!(values.single),
          multiSelectionEnabled: isMultiple,
          emptySelectionAllowed: isMultiple,
          isEnabled: isOptionEnabled,
          direction: direction,
          semanticLabel: semanticLabel,
          minimumSize: Size.zero,
          layoutBuilder: (context, segments) => _Strip(
            index: index,
            padding: paddingOf(context, box),
            direction: direction,
            motion: indicator.motion,
            indicator: isMultiple ? null : indicatorBox(isThere: index >= 0),
            segments: segments,
          ),
          itemBuilder: (context, option, states) {
            final isChosen = states.contains(WidgetState.selected);
            final base = isChosen ? onIndicator : inBox;
            final look = lookOf(
              context,
              base: base,
              plain: Style(
                // Together with the box around it.
                minHeight: max(34, base.target - 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                color: base.tint(0),
                shape: base.corners(0.875),
                textStyle: TextStyle(
                  color: base.ink,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
                motion: base.motion,
                focused: base.focusLine,
                selected: Style(textStyle: TextStyle(color: base.ink)),
                // The box around them already shows it if all of them are.
                disabled: isDisabled ? null : BaseLook.disabled,
              ),
              part: (theme) => theme.segment,
              own: segmentStyle,
              states: states,
              answersTo: answersToPress,
            );
            final segment = Semantics(
              selected: isOnIPhone ? isChosen : null,
              child: Part(
                look: look,
                states: states,
                child: Hug(child: IconsLikeText(child: options[option]!)),
              ),
            );
            if (!isMultiple) return segment;
            return Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(child: indicatorBox(isThere: isChosen)),
                segment,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Remembers where the indicator was if nothing is chosen any more.
class _Strip extends StatefulWidget {
  const _Strip({
    required this.index,
    required this.padding,
    required this.direction,
    required this.motion,
    required this.indicator,
    required this.segments,
  });

  final int index;
  final EdgeInsets padding;
  final Axis direction;
  final StyleMotion? motion;
  final Widget? indicator;
  final List<Widget> segments;

  @override
  State<_Strip> createState() => _StripState();
}

class _StripState extends State<_Strip> {
  late int _index = max(0, widget.index);

  /// Whether the indicator was somewhere else for another reason than a choice.
  bool _appears = false;

  @override
  void didUpdateWidget(_Strip oldWidget) {
    super.didUpdateWidget(oldWidget);
    final count = widget.segments.length;
    _appears = oldWidget.index < 0 || oldWidget.segments.length != count;
    if (widget.index >= 0) _index = widget.index;
    _index = min(_index, max(0, count - 1));
  }

  @override
  Widget build(BuildContext context) => Gliding(
    places: [_index.toDouble()],
    areNew: _appears,
    padding: widget.padding,
    motion: widget.motion,
    builder: (context, place) => SegmentStrip(
      place: place,
      direction: widget.direction,
      indicator: widget.indicator,
      segments: widget.segments,
    ),
  );
}
