import 'package:animated_styled_ui/src/field.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/marks.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field that opens a list of options.
///
/// ```dart
/// StyledSelect(
///   labelText: 'Size',
///   options: const {'s': 'Small', 'm': 'Medium', 'l': 'Large'},
///   value: size,
///   onChanged: (size) => setState(() => this.size = size),
/// )
/// ```
///
/// In a form, put it in a [RawFormField], like any other control. If it is
/// wrong, a [RawForm] goes to the [focusNode]:
///
/// ```dart
/// RawFormField<String>(
///   focusNode: sizeFocus,
///   validator: (size) => size == null ? 'Please choose a size.' : null,
///   builder: (field) => StyledSelect(
///     focusNode: sizeFocus,
///     options: sizes,
///     value: field.value,
///     onChanged: field.didChange,
///     errorText: field.errorText,
///   ),
/// )
/// ```
///
/// It is as wide as it can be. With [Style.width], you can limit that. In a
/// [Row], put it in an [Expanded].
class StyledSelect<T extends Object> extends StatefulWidget {
  /// Creates a field with options.
  const StyledSelect({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.isOptionEnabled,
    this.itemBuilder,
    this.labelText,
    this.hintText,
    this.helperText,
    this.errorText,
    this.isRequired = false,
    this.leading,
    this.trailing,
    this.style,
    this.hintStyle,
    this.labelStyle,
    this.helperStyle,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.focusNode,
  });

  /// The options, and what each one is called.
  final Map<T, String> options;

  /// The chosen option, or null.
  final T? value;

  /// Called when somebody chooses an option. Without it, the select is
  /// disabled.
  final ValueChanged<T>? onChanged;

  /// Whether somebody can choose an option. Without it, that is always so.
  final bool Function(T option)? isOptionEnabled;

  /// Builds what is in the row of an option, if that is more than its text. It
  /// is also in the field while this option is chosen.
  final Widget Function(BuildContext context, T option)? itemBuilder;

  /// What the select is about. It is above the field.
  final String? labelText;

  /// What is in the field while nothing is chosen.
  final String? hintText;

  /// What helps to choose. It is below the field.
  final String? helperText;

  /// What is wrong. Then this replaces the [helperText].
  final String? errorText;

  /// Whether something has to be chosen. Then the label has an asterisk, and a
  /// screen reader says it.
  final bool isRequired;

  /// What is at the start of the field, such as an [Icon].
  final Widget? leading;

  /// What is at the end of the field. Without it, this is an arrow that turns
  /// around while the list is open.
  final Widget? trailing;

  /// What the field looks like, on top of [StyledThemeData.select]. While its
  /// list is open, it is in the state [WidgetState.focused].
  final Style? style;

  /// What the hint looks like, on top of [StyledThemeData.fieldHint].
  final Style? hintStyle;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper]. An error is in the state
  /// [WidgetState.error].
  final Style? helperStyle;

  /// What the box around the options looks like, on top of
  /// [StyledThemeData.menu]. Its [Style.hidden] says how it opens. With a
  /// [Style.maxHeight], a long list scrolls earlier.
  final Style? menuStyle;

  /// What each option looks like, on top of [StyledThemeData.menuItem]. The
  /// chosen one is in the state [WidgetState.selected].
  final Style? itemStyle;

  /// What a screen reader calls the select, if there is no [labelText].
  final String? semanticLabel;

  /// Lets you give the select the focus.
  final FocusNode? focusNode;

  @override
  State<StyledSelect<T>> createState() => _StyledSelectState<T>();
}

class _StyledSelectState<T extends Object> extends State<StyledSelect<T>> {
  FocusNode? _ownNode;
  FocusNode get _node =>
      widget.focusNode ?? (_ownNode ??= FocusNode(debugLabel: 'StyledSelect'));

  @override
  void didUpdateWidget(StyledSelect<T> oldWidget) {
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

  Widget _option(BuildContext context, T option) =>
      widget.itemBuilder?.call(context, option) ??
      Text(widget.options[option]!);

  @override
  Widget build(BuildContext context) {
    assert(
      widget.value == null || widget.options.containsKey(widget.value),
      'The value of this StyledSelect is ${widget.value}, but there is no such '
      'option.',
    );
    final base = BaseLook.of(context);
    Style fieldLook(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: plainField(base, isWrong: states.contains(WidgetState.error)),
      part: (theme) => theme.select,
      own: widget.style,
      states: states,
    );
    Style menuLook(RawPopoverSide? side) => lookOf(
      context,
      base: base,
      plain: plainSurface(base).merge(
        plainClosed(
          side,
          Directionality.of(context),
        ).merge(const Style(padding: EdgeInsets.all(4))),
      ),
      part: (theme) => theme.menu,
      own: widget.menuStyle,
    );
    final isDisabled = widget.onChanged == null;
    return Place(
      look: fieldLook({if (isDisabled) WidgetState.disabled}),
      usualWidth: Place.fieldWidth,
      child: StyledField(
        labelText: widget.labelText,
        helperText: widget.helperText,
        errorText: widget.errorText,
        isRequired: widget.isRequired,
        enabled: !isDisabled,
        focusNode: _node,
        labelStyle: widget.labelStyle,
        helperStyle: widget.helperStyle,
        child: RawSelect<T>(
          options: widget.options.keys.toList(),
          value: widget.value,
          onChanged: widget.onChanged,
          isOptionEnabled: widget.isOptionEnabled,
          displayStringForOption: (option) => widget.options[option]!,
          semanticLabel: widget.semanticLabel ?? widget.labelText,
          focusNode: _node,
          // A long list starts where the chosen option is.
          pointerOpenPlace: RawSelectOpenPlace.chosen,
          fieldBuilder: (context, field) => RawButton(
            focusNode: field.focusNode,
            onPressed: field.toggle,
            expanded: field.isOpen,
            isError: RawInputDecorator.isErrorOf(context),
            semanticLabel: widget.semanticLabel,
            semanticValue: field.label,
            builder: (context, states, _) {
              final shown = {...states, if (field.isOpen) WidgetState.focused};
              final look = fieldLook(shown), inBox = base.inside(look);
              final box = Part(
                look: lookInside(look, isWide: true),
                states: shown,
                child: ItemRow(
                  leading: widget.leading,
                  trailing: widget.trailing ?? _TurningArrow(field.isOpen),
                  child: switch (field.value) {
                    final value? => _option(context, value),
                    null => Part(
                      look: lookOf(
                        context,
                        base: inBox,
                        plain: plainHint(inBox),
                        part: (theme) => theme.fieldHint,
                        own: widget.hintStyle,
                        states: shown,
                      ),
                      states: shown,
                      child: Text(widget.hintText ?? ''),
                    ),
                  },
                ),
              );
              return CursorComesBack(isOpen: field.isOpen, child: box);
            },
          ),
          presentation: RawSelectPresentation.popover(
            // A tap beside it should not do anything else, too.
            consumeOutsideTaps: true,
            motion: rawMotionOf(menuLook(null).motion),
            surfaceBuilder: (context, info, menu) => Part.opening(
              look: menuLook(info.side),
              open: info.animation,
              child: menu.buildList(context),
            ),
          ),
          optionBuilder: (context, option, states) {
            final base = BaseLook.of(context);
            final look = lookOf(
              context,
              base: base,
              plain: plainItem(base),
              part: (theme) => theme.menuItem,
              own: widget.itemStyle,
              states: states,
              answersTo: answersToAll,
            );
            return Part(
              look: look,
              states: states,
              child: ItemRow(child: _option(context, option)),
            );
          },
        ),
      ),
    );
  }
}

/// An arrow that points up while something is open.
class _TurningArrow extends StatelessWidget {
  const _TurningArrow(this.isOpen);

  final bool isOpen;

  @override
  Widget build(BuildContext context) => StyledContainer.controlled(
    states: const {},
    style: Style(
      turns: isOpen ? 0.5 : 0,
      motion: motionIn(context, BaseLook.of(context).slowMotion),
    ),
    child: const DownArrow(),
  );
}
