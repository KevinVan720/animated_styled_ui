import 'package:animated_styled_ui/src/choice.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Several [StyledRadio]s of which only one can be chosen.
///
/// The arrow keys move from one to the next. All of them only have to be
/// somewhere in the [child].
///
/// ```dart
/// StyledRadioGroup<String>(
///   value: size,
///   onChanged: (size) => setState(() => this.size = size),
///   semanticLabel: 'Size',
///   child: const Column(
///     crossAxisAlignment: CrossAxisAlignment.start,
///     children: [
///       StyledRadio(value: 's', label: Text('Small')),
///       StyledRadio(value: 'l', label: Text('Large')),
///     ],
///   ),
/// )
/// ```
class StyledRadioGroup<T extends Object> extends StatelessWidget {
  /// Creates a group.
  const StyledRadioGroup({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    required this.child,
  });

  /// Which one is chosen. It has the same [StyledRadio.value].
  final T? value;

  /// Called when somebody chooses another one. Without it, all of them are
  /// disabled.
  final ValueChanged<T>? onChanged;

  /// What a screen reader calls the group.
  final String? semanticLabel;

  /// Where the [StyledRadio]s are.
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: semanticLabel != null,
    explicitChildNodes: semanticLabel != null,
    label: semanticLabel,
    child: RadioGroup<T>(
      groupValue: value,
      onChanged: (value) {
        if (value != null) onChanged?.call(value);
      },
      child: _GroupState(
        isEnabled: onChanged != null,
        child: RawRadioGroupTraversal<T>(child: child),
      ),
    ),
  );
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
      ).merge(const Style(shape: CircleBorder())),
      part: (theme) => theme.radio,
      own: widget.style,
      states: states,
      answersTo: answersToPress,
    );
    return RawTapTargetPadding(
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
          return Listener(
            behavior: HitTestBehavior.opaque,
            child: widget.semanticLabel == null
                ? row
                : Semantics(
                    label: widget.semanticLabel,
                    excludeSemantics: true,
                    child: row,
                  ),
          );
        },
      ),
    );
  }
}
