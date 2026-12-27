import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/checkbox.dart';
import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/options.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Several checkboxes that belong together.
///
/// ```dart
/// StyledCheckboxGroup(
///   labelText: 'Tell me about',
///   options: const {'orders': 'Orders', 'news': 'News'},
///   values: alerts,
///   onChanged: (alerts) => setState(() => this.alerts = alerts),
/// )
/// ```
///
/// In a form, put it in a [RawFormField], like a `StyledSelect`.
class StyledCheckboxGroup<T extends Object> extends StatelessWidget {
  /// Creates some checkboxes.
  const StyledCheckboxGroup({
    super.key,
    required this.options,
    required this.values,
    required this.onChanged,
    this.isOptionEnabled,
    this.selectAllLabel,
    this.direction = Axis.vertical,
    this.labelText,
    this.helperText,
    this.errorText,
    this.required = false,
    this.checkboxStyle,
    this.markStyle,
    this.optionStyle,
    this.labelStyle,
    this.helperStyle,
    this.semanticLabel,
    this.focusNode,
  });

  /// The options, and what each one is called.
  final Map<T, String> options;

  /// The options that are checked.
  final Set<T> values;

  /// Called with all checked options when somebody checks or clears one.
  /// Without it, all of them are disabled.
  final ValueChanged<Set<T>>? onChanged;

  /// Whether somebody can check or clear an option. Without it, that is always
  /// so.
  final bool Function(T option)? isOptionEnabled;

  /// What the checkbox is called that checks or clears all the others. Without
  /// this, there is none.
  final String? selectAllLabel;

  /// Whether the options are below each other, or beside each other in as many
  /// lines as they need.
  final Axis direction;

  /// What the options are about. It is above them.
  final String? labelText;

  /// What helps to choose. It is below the options.
  final String? helperText;

  /// What is wrong. Then this replaces the [helperText].
  final String? errorText;

  /// Whether something has to be checked. Then the label has an asterisk, and a
  /// screen reader says it.
  final bool required;

  /// What each box looks like, on top of [StyledThemeData.checkbox].
  final Style? checkboxStyle;

  /// What the mark in a box looks like, on top of
  /// [StyledThemeData.checkboxMark].
  final Style? markStyle;

  /// What the text of an option looks like, on top of
  /// [StyledThemeData.checkboxLabel].
  final Style? optionStyle;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper]. An error is in the state
  /// [WidgetState.error].
  final Style? helperStyle;

  /// What a screen reader calls the group, if there is no [labelText].
  final String? semanticLabel;

  /// Lets you give the group the focus. Then its first checkbox has it.
  final FocusNode? focusNode;

  Widget _box(
    Key key, {
    required bool? value,
    required String label,
    required ValueChanged<bool>? onChanged,
  }) => StyledCheckbox(
    key: key,
    value: value,
    onChanged: onChanged,
    label: Text(label),
    style: checkboxStyle,
    markStyle: markStyle,
    labelStyle: optionStyle,
  );

  @override
  Widget build(BuildContext context) => OwnFocus(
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
      child: RawCheckboxGroup<T>(
        options: options.keys.toList(),
        value: values,
        onChanged: onChanged,
        isEnabled: isOptionEnabled,
        builder: (context, group) => SharedFocus(
          focusNode: node,
          child: ComeAndGo(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (selectAllLabel case final label?)
                _box(
                  const PartKey('all'),
                  value: group.allChecked,
                  label: label,
                  onChanged: group.onAllChanged,
                ),
              Place(
                key: const PartKey('options'),
                look: Style(
                  // They are below the text of the one for all of them.
                  margin: EdgeInsetsDirectional.only(
                    start: selectAllLabel == null
                        ? 0
                        : checkboxLabelStart(
                            context,
                            checkboxStyle,
                            optionStyle,
                          ),
                  ),
                  motion: BaseLook.of(context).slowMotion,
                ),
                child: Options(
                  direction: direction,
                  children: [
                    for (final item in group.items)
                      _box(
                        // This can't be mistaken for the number of a child.
                        PartKey((item.value,)),
                        value: item.checked,
                        label: options[item.value]!,
                        onChanged: item.onChanged,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
