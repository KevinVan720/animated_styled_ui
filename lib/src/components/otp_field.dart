import 'dart:math' show max;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/field_input.dart';
import 'package:animated_styled_ui/src/form_text.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/text_menu.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field for a code from a message or from another app, with a box for each
/// digit.
///
/// ```dart
/// StyledOtpField(
///   labelText: 'Code',
///   helperText: 'We have sent it to your phone.',
///   autofocus: true,
///   onCompleted: checkCode,
/// )
/// ```
///
/// All boxes are one field. So a phone can fill in the code from a message, and
/// somebody can paste it. A whole code takes the place of what is there. The
/// digits go from left to right in every language.
///
/// In a [RawForm] or in Flutter's [Form], it is a [FormField], like a
/// `StyledTextField`.
class StyledOtpField extends StatefulWidget {
  /// Creates a field for a code.
  const StyledOtpField({
    super.key,
    this.length = 6,
    this.controller,
    this.focusNode,
    this.labelText,
    this.helperText,
    this.errorText,
    this.required = false,
    this.enabled = true,
    this.obscureText = false,
    this.autofocus = false,
    this.onChanged,
    this.onCompleted,
    this.onSaved,
    this.validator,
    this.autovalidateMode,
    this.style,
    this.labelStyle,
    this.helperStyle,
    this.semanticLabel,
  }) : assert(length > 0);

  /// How many digits the code has.
  final int length;

  /// Lets you read and change the code. Without one, the field has its own.
  final TextEditingController? controller;

  /// Lets you give the field the focus.
  final FocusNode? focusNode;

  /// What the code is for. It is above the boxes.
  final String? labelText;

  /// What helps to fill it in. It is below the boxes.
  final String? helperText;

  /// What is wrong. This also wins against the [validator].
  final String? errorText;

  /// Whether it has to be filled in. Then the label has an asterisk, and a
  /// screen reader says it. The [validator] still has to check it.
  final bool required;

  /// Whether the field can be used.
  final bool enabled;

  /// Whether there are dots in place of the digits, as for the PIN of a card.
  final bool obscureText;

  /// Whether the field has the focus at the start.
  final bool autofocus;

  /// Called each time that there is something else in the boxes.
  final ValueChanged<String>? onChanged;

  /// Called with the code when its last digit is there.
  final ValueChanged<String>? onCompleted;

  /// Called with the code when the form is saved.
  final FormFieldSetter<String>? onSaved;

  /// Finds out what is wrong with the code, or returns null.
  final FormFieldValidator<String>? validator;

  /// When the [validator] is called. Otherwise, the form decides that.
  final AutovalidateMode? autovalidateMode;

  /// What each box looks like, on top of [StyledThemeData.otpSlot]. While the
  /// field has the focus, the box for the next digit is in the state
  /// [WidgetState.focused]. Those with a digit are [WidgetState.selected].
  final Style? style;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper].
  final Style? helperStyle;

  /// What a screen reader calls the field, if there is no [labelText]. Without
  /// both, it is a "One-time code" in the language of the app.
  final String? semanticLabel;

  @override
  State<StyledOtpField> createState() => _StyledOtpFieldState();
}

class _StyledOtpFieldState extends State<StyledOtpField> with FieldInputState {
  @override
  TextEditingController? controllerOf(StyledOtpField field) => field.controller;

  @override
  FocusNode? focusNodeOf(StyledOtpField field) => field.focusNode;

  @override
  late final String firstText = widget.controller?.text ?? '';

  late var _code = _newCode();

  /// If the [controller] has more than the digits of a code, the rest goes after
  /// this frame. The app may listen to it, and can't hear about that while it is
  /// being built.
  RawOtpController _newCode() {
    final length = widget.length, text = controller.text;
    if (text.length <= length && !text.contains(RegExp(r'\D'))) {
      return RawOtpController(length: length, text: controller);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _code.dispose();
        _code = RawOtpController(length: widget.length, text: controller);
      });
    });
    return RawOtpController(
      length: max(length, text.length),
      allowed: RegExp(r'[\s\S]'),
      text: controller,
    );
  }

  @override
  void didUpdateWidget(StyledOtpField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_code.text == controller && _code.length == widget.length) return;
    _code.dispose();
    _code = _newCode();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  /// Keeps the digits of what somebody types or pastes, in the way that a
  /// server knows them.
  TextEditingValue _onlyDigits(TextEditingValue before, TextEditingValue now) {
    final words = RawWidgetsLocalizations.of(context);
    var code = [
      for (final letter in now.text.characters)
        ?words.parseDecimal(letter)?.round(),
    ].join();
    // The cursor is always at the end. So without this, nobody could paste a
    // new code after a wrong one.
    if (code.startsWith(before.text)) {
      final added = code.substring(before.text.length);
      if (added.length >= widget.length) code = added;
    }
    return TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
  }

  /// ui_core only says that a code is complete if a digit was missing before,
  /// and not if it comes in place of a wrong one.
  void _onChanged(String code) {
    widget.onChanged?.call(code);
    if (code.length == widget.length) widget.onCompleted?.call(code);
  }

  Widget _menu(
    TextSelectionToolbarAnchors anchors,
    List<ContextMenuButtonItem> items,
  ) {
    final field = focusNode.context
        ?.findAncestorStateOfType<EditableTextState>();
    // Everything else has to ask there before it can paste.
    if (field != null && SystemContextMenu.isSupportedByField(field)) {
      return SystemContextMenu.editableText(
        editableTextState: field,
        items: const [IOSSystemContextMenuItemPaste()],
      );
    }
    // A press in the menu is one in the field, and in a popover around that.
    // Otherwise, both would be gone before they get what somebody pastes.
    final menu = TextFieldTapRegion(
      child: TextMenu(page: context, anchors: anchors, items: items),
    );
    final popover = RawPopoverTapRegion.groupIdOf(context);
    return popover == null ? menu : TapRegion(groupId: popover, child: menu);
  }

  @override
  Widget build(BuildContext context) => FormText(
    controller: controller,
    focusNode: focusNode,
    initialValue: firstText,
    validator: widget.validator,
    onSaved: widget.onSaved,
    autovalidateMode: widget.autovalidateMode,
    enabled: widget.enabled,
    forceErrorText: widget.errorText,
    builder: (form) => StyledField(
      labelText: widget.labelText,
      helperText: widget.helperText,
      errorText: form.errorText,
      required: widget.required,
      enabled: widget.enabled,
      focusNode: focusNode,
      labelStyle: widget.labelStyle,
      helperStyle: widget.helperStyle,
      semanticLabel:
          widget.semanticLabel ??
          RawWidgetsLocalizations.of(context).oneTimeCodeLabel,
      child: OwnPlaces(
        child: RawOtpField(
          controller: _code,
          focusNode: focusNode,
          autofocus: widget.autofocus,
          enabled: widget.enabled,
          obscureText: widget.obscureText,
          // The field around it has its name.
          semanticLabel: '',
          inputFormatters: [TextInputFormatter.withFunction(_onlyDigits)],
          onChanged: _onChanged,
          contextMenuBuilder: (context, anchors, items) =>
              _menu(anchors, items),
          layoutBuilder: _layOut,
          slotBuilder: _slot,
        ),
      ),
    ),
  );

  Style _lookIn(BuildContext context, Set<WidgetState> states) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: plainField(base, isWrong: states.contains(WidgetState.error))
          .merge(
            Style(
              width: max(40, base.target),
              minHeight: 48,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: EdgeInsets.zero,
              childAlignment: Alignment.center,
              textStyle: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      kind: (theme) => theme.fields,
      part: (theme) => theme.otpSlot,
      own: widget.style,
      states: states,
    );
  }

  /// Puts the boxes beside each other. If there is too little space for them,
  /// all of them get smaller, but not what is between them.
  Widget _layOut(BuildContext context, List<Widget> slots) {
    final look = _lookIn(context, const {}), motion = look.motion;
    final margin = (look.margin ?? EdgeInsets.zero).resolve(TextDirection.ltr);
    final EdgeInsets(:top, :bottom, :horizontal) = margin;
    return Place(
      look: Style(
        margin: EdgeInsets.only(top: top, bottom: bottom),
        motion: motion,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, slot) in slots.indexed) ...[
            if (index > 0)
              MovingBox(
                style: Style(width: horizontal, motion: motion),
              ),
            Flexible(child: slot),
          ],
        ],
      ),
    );
  }

  Widget _slot(BuildContext context, RawOtpSlot slot) {
    final states = {
      if (!slot.enabled) WidgetState.disabled,
      if (slot.enabled && slot.hovered) WidgetState.hovered,
      if (slot.active && slot.focused) WidgetState.focused,
      if (slot.filled) WidgetState.selected,
      if (slot.isError) WidgetState.error,
    };
    final look = _lookIn(context, states);
    final text = slot.filled && slot.obscured ? '•' : slot.character;
    return Part(
      look: lookInside(look),
      states: states,
      child: Changing(
        value: text,
        motion: look.motion,
        child: Text(text, maxLines: 1, softWrap: false),
      ),
    );
  }
}
