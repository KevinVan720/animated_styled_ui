import 'dart:ui' show SemanticsInputType;

import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/field_input.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field for what somebody looks for.
///
/// ```dart
/// StyledSearchField(
///   hintText: 'Search in 312 recipes',
///   onChanged: (text) => setState(() => query = text),
///   style: const Style(shape: StadiumBorder()),
/// )
/// ```
///
/// As soon as there is a text in it, it has a cross that clears it. The escape
/// key does the same. If the field is empty, that key does what it does
/// elsewhere, such as closing a dialog.
///
/// It usually has no label: its icon and its hint say enough. If you need one,
/// put it in a `StyledField`.
///
/// It is as wide as it can be. With [Style.width], you can limit that. In a
/// [Row], put it in an [Expanded].
class StyledSearchField extends StatefulWidget {
  /// Creates a field for what somebody looks for.
  const StyledSearchField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.style,
    this.hintStyle,
    this.buttonStyle,
    this.semanticLabel,
  });

  /// Lets you read and change the text. Without one, the field has its own.
  final TextEditingController? controller;

  /// Lets you give the field the focus.
  final FocusNode? focusNode;

  /// What is in the field while it is empty. Without it, this is "Search" in
  /// the language of the app.
  final String? hintText;

  /// Whether the field can be used.
  final bool enabled;

  /// Whether the field has the focus at the start.
  final bool autofocus;

  /// Called with the text each time that somebody has changed or cleared it.
  final ValueChanged<String>? onChanged;

  /// Called with the text for the enter key, or for the search key of a phone.
  final ValueChanged<String>? onSubmitted;

  /// What the box around the text looks like, on top of
  /// [StyledThemeData.searchField]. Its [Style.textStyle] is that of the text.
  final Style? style;

  /// What the hint looks like, on top of [StyledThemeData.fieldHint].
  final Style? hintStyle;

  /// What the cross looks like, on top of [StyledThemeData.innerButton].
  final Style? buttonStyle;

  /// What a screen reader calls the field, if that isn't the [hintText].
  final String? semanticLabel;

  @override
  State<StyledSearchField> createState() => _StyledSearchFieldState();
}

class _StyledSearchFieldState extends State<StyledSearchField>
    with FieldInputState {
  @override
  TextEditingController? controllerOf(StyledSearchField field) =>
      field.controller;

  @override
  FocusNode? focusNodeOf(StyledSearchField field) => field.focusNode;

  void _clear() {
    controller.clear();
    widget.onChanged?.call('');
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        controller.text.isEmpty ||
        // An input method needs the key to give up a word.
        !controller.value.composing.isCollapsed) {
      return KeyEventResult.ignored;
    }
    _clear();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    final StyledSearchField(:enabled, :semanticLabel) = widget;
    final isWrong = RawInputDecorator.isErrorOf(context);
    final states = statesOf(isEnabled: enabled, isWrong: isWrong);
    final look = lookOf(
      context,
      base: base,
      plain: plainField(base, isWrong: isWrong),
      kind: (theme) => theme.fields,
      part: (theme) => theme.searchField,
      own: widget.style,
      states: states,
    );
    final hint = widget.hintText ?? words.searchFieldLabel;
    return Place(
      look: look,
      usualWidth: Place.fieldWidth,
      child: StyledField(
        semanticLabel: semanticLabel ?? hint,
        enabled: enabled,
        focusNode: focusNode,
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          includeSemantics: false,
          onKeyEvent: _onKey,
          child: Semantics(
            inputType: SemanticsInputType.search,
            child: FieldInput(
              look: look,
              states: states,
              statesController: statesController,
              controller: controller,
              focusNode: focusNode,
              hintText: hint,
              hintStyle: widget.hintStyle,
              enabled: enabled,
              autofocus: widget.autofocus,
              textInputAction: TextInputAction.search,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              builder: (input) => FieldBox(
                look: look,
                states: states,
                leading: StyledGlyph(
                  RawGlyph.search,
                  color: base.inside(look).tint(0.62),
                ),
                trailing: InnerButtons([
                  InnerButton(
                    canGrow: true,
                    icon: const StyledGlyph(RawGlyph.clear),
                    semanticLabel: words.clearButtonTooltip,
                    // The escape key does the same.
                    isFocusable: false,
                    isThere: enabled && controller.text.isNotEmpty,
                    onPressed: () {
                      _clear();
                      focusNode.requestFocus();
                    },
                    style: widget.buttonStyle,
                  ),
                ]),
                child: input,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
