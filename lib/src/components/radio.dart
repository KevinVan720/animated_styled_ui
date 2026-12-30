import 'package:animated_styled_ui/src/choice.dart';
import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/options.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/press_once.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Several options of which only one can be chosen.
///
/// ```dart
/// StyledRadioGroup(
///   labelText: 'Size',
///   options: const {'s': 'Small', 'm': 'Medium', 'l': 'Large'},
///   value: size,
///   onChanged: (size) => setState(() => this.size = size),
/// )
/// ```
///
/// The arrow keys move from one to the next. In a form, put it in a
/// [RawFormField], like a `StyledSelect`.
class StyledRadioGroup<T extends Object> extends StatelessWidget {
  /// Creates a radio button for each option.
  const StyledRadioGroup({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.isOptionEnabled,
    this.direction = Axis.vertical,
    this.labelText,
    this.helperText,
    this.errorText,
    this.required = false,
    this.radioStyle,
    this.markStyle,
    this.optionStyle,
    this.labelStyle,
    this.helperStyle,
    this.semanticLabel,
    this.focusNode,
  }) : child = null;

  /// Creates a group with [StyledRadio]s of your own. All of them only have to
  /// be somewhere in the [child].
  ///
  /// ```dart
  /// StyledRadioGroup.custom(
  ///   value: color,
  ///   onChanged: (color) => setState(() => this.color = color),
  ///   semanticLabel: 'Color',
  ///   child: Row(
  ///     children: [
  ///       for (final MapEntry(key: name, value: color) in colors.entries)
  ///         StyledRadio(
  ///           value: color,
  ///           semanticLabel: name,
  ///           style: Style(color: color, side: BorderSide.none),
  ///         ),
  ///     ],
  ///   ),
  /// )
  /// ```
  const StyledRadioGroup.custom({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    required Widget this.child,
  }) : options = const {},
       isOptionEnabled = null,
       direction = Axis.vertical,
       labelText = null,
       helperText = null,
       errorText = null,
       required = false,
       radioStyle = null,
       markStyle = null,
       optionStyle = null,
       labelStyle = null,
       helperStyle = null,
       focusNode = null;

  /// The options, and what each one is called.
  final Map<T, String> options;

  /// The chosen option, or null.
  final T? value;

  /// Called when somebody chooses another one. Without it, all of them are
  /// disabled.
  final ValueChanged<T>? onChanged;

  /// Whether somebody can choose an option. Without it, that is always so.
  final bool Function(T option)? isOptionEnabled;

  /// Whether the options are below each other, or beside each other in as many
  /// lines as they need.
  final Axis direction;

  /// What the options are about. It is above them.
  final String? labelText;

  /// What helps to choose. It is below the options.
  final String? helperText;

  /// What is wrong. Then this replaces the [helperText].
  final String? errorText;

  /// Whether one of them has to be chosen. Then the label has an asterisk, and
  /// a screen reader says it.
  final bool required;

  /// What each circle looks like, on top of [StyledThemeData.radio].
  final Style? radioStyle;

  /// What the dot in a circle looks like, on top of
  /// [StyledThemeData.radioMark].
  final Style? markStyle;

  /// What the text of an option looks like, on top of
  /// [StyledThemeData.radioLabel].
  final Style? optionStyle;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper]. An error is in the state
  /// [WidgetState.error].
  final Style? helperStyle;

  /// What a screen reader calls the group, if there is no [labelText].
  final String? semanticLabel;

  /// Lets you give the group the focus. Then the chosen option has it, or the
  /// first one.
  final FocusNode? focusNode;

  /// Where the [StyledRadio]s of a [StyledRadioGroup.custom] are.
  final Widget? child;

  Widget _group(Widget child) => RadioGroup<T>(
    groupValue: value,
    onChanged: (value) {
      if (value != null) onChanged?.call(value);
    },
    child: _GroupState(
      isEnabled: onChanged != null,
      child: RawRadioGroupTraversal<T>(child: child),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (child case final child?) {
      return Semantics(
        container: semanticLabel != null,
        explicitChildNodes: semanticLabel != null,
        label: semanticLabel,
        child: _group(child),
      );
    }
    return OwnFocus(
      given: focusNode,
      builder: (context, node) => StyledField(
        labelText: labelText,
        helperText: helperText,
        errorText: errorText,
        required: required,
        enabled: onChanged != null,
        focusNode: node,
        labelStyle: labelStyle,
        helperStyle: helperStyle,
        semanticLabel: semanticLabel,
        child: _group(
          SharedFocus(
            focusNode: node,
            child: Options(
              direction: direction,
              children: [
                for (final MapEntry(key: option, value: text)
                    in options.entries)
                  StyledRadio(
                    // This can't be mistaken for the number of a child.
                    key: PartKey((option,)),
                    value: option,
                    enabled: isOptionEnabled?.call(option) ?? true,
                    label: Text(text),
                    style: radioStyle,
                    markStyle: markStyle,
                    labelStyle: optionStyle,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tells each radio whether its group can be used.
class _GroupState extends InheritedWidget {
  const _GroupState({required this.isEnabled, required super.child});

  final bool isEnabled;

  @override
  bool updateShouldNotify(_GroupState oldWidget) =>
      isEnabled != oldWidget.isEnabled;
}

/// One choice of a [StyledRadioGroup], or of Flutter's own [RadioGroup].
class StyledRadio<T extends Object> extends StatefulWidget {
  /// Creates a choice.
  const StyledRadio({
    super.key,
    required this.value,
    this.enabled = true,
    this.label,
    this.style,
    this.markStyle,
    this.labelStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// What the group gets if somebody chooses it.
  final T value;

  /// Whether it can be chosen.
  final bool enabled;

  /// What it is about. A tap on it counts, too.
  final Widget? label;

  /// What the circle looks like, on top of [StyledThemeData.radio]. If it is
  /// the chosen one, it is in the state [WidgetState.selected], and so are the
  /// mark and the label.
  final Style? style;

  /// What the dot in the circle looks like, on top of
  /// [StyledThemeData.radioMark].
  final Style? markStyle;

  /// What the box around the [label] looks like, on top of
  /// [StyledThemeData.radioLabel].
  final Style? labelStyle;

  /// What a screen reader says instead of the [label]. Without a label, a radio
  /// needs one.
  final String? semanticLabel;

  /// Lets you give the radio the focus.
  final FocusNode? focusNode;

  /// Whether the radio has the focus at the start.
  final bool autofocus;

  @override
  State<StyledRadio<T>> createState() => _StyledRadioState<T>();
}

class _StyledRadioState<T extends Object> extends State<StyledRadio<T>> {
  FocusNode? _ownNode;
  FocusNode get _node =>
      widget.focusNode ??
      (_ownNode ??= FocusNode(debugLabel: 'StyledRadio ${widget.value}'));

  @override
  void didUpdateWidget(StyledRadio<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode == null && widget.focusNode != null) {
      _ownNode?.dispose();
      _ownNode = null;
    }
  }

  @override
  void dispose() {
    _ownNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context), label = widget.label;
    final group = context.dependOnInheritedWidgetOfExactType<_GroupState>();
    final registry = RadioGroup.maybeOf<T>(context);
    final isError = RawInputDecorator.isErrorOf(context);
    assert(
      registry != null || !widget.enabled || kReleaseMode,
      'A StyledRadio<$T> has to be in a StyledRadioGroup<$T>.',
    );
    Style boxLook(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: plainChoice(
        base,
        isMarked: states.contains(WidgetState.selected),
        mark: givenColorOf(
          context,
          part: (theme) => theme.radioMark,
          own: widget.markStyle,
          states: states,
        ),
      ).merge(const Style(shape: CircleBorder())),
      part: (theme) => theme.radio,
      own: widget.style,
      states: states,
      answersTo: answersToPress,
    );
    return PressOnce(
      child: RawTapTargetPadding(
        alignment: label == null
            ? AlignmentDirectional.center
            : AlignmentDirectional.centerStart,
        child: RawRadio<T>(
          value: widget.value,
          mouseCursor: WidgetStateMouseCursor.clickable,
          toggleable: false,
          focusNode: _node,
          autofocus: widget.autofocus,
          groupRegistry: registry,
          enabled:
              widget.enabled && registry != null && (group?.isEnabled ?? true),
          builder: (context, state) {
            final states = {
              ...state.states,
              // Flutter doesn't count this as a state.
              if (state.downPosition != null) WidgetState.pressed,
              if (isError) WidgetState.error,
            };
            final row = ChoiceRow(
              states: states,
              semanticLabel: widget.semanticLabel,
              label: label,
              labelLook: lookOf(
                context,
                base: base,
                plain: plainChoiceLabel(
                  base,
                  const EdgeInsetsDirectional.only(start: 10),
                ),
                part: (theme) => theme.radioLabel,
                own: widget.labelStyle,
                states: states,
              ),
              control: Part(
                look: boxLook(states),
                states: states,
                child: Center(
                  child: Part(
                    look: lookOf(
                      context,
                      base: base,
                      plain:
                          plainMark(
                            base,
                            box: boxLook({...states, WidgetState.selected}),
                          ).merge(
                            const Style(
                              width: 8,
                              height: 8,
                              shape: CircleBorder(),
                            ),
                          ),
                      part: (theme) => theme.radioMark,
                      own: widget.markStyle,
                      states: states,
                    ),
                    states: states,
                  ),
                ),
              ),
            );
            // Without this, only the letters of the label would answer to a tap.
            return Listener(behavior: HitTestBehavior.opaque, child: row);
          },
        ),
      ),
    );
  }
}
