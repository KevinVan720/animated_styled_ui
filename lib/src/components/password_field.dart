import 'package:animated_styled_ui/src/components/text_field.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/one_of.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field for a password, with a button that shows it.
///
/// ```dart
/// StyledPasswordField(
///   labelText: 'Password',
///   helperText: 'At least 12 characters.',
///   isNew: true,
///   validator: (password) =>
///       password!.length < 12 ? 'This is too short.' : null,
///   onSaved: (password) => this.password = password,
/// )
/// ```
///
/// It is a [StyledTextField], also in a form, and it has the same style in a
/// theme.
class StyledPasswordField extends StatefulWidget {
  /// Creates a field for a password.
  const StyledPasswordField({
    super.key,
    this.controller,
    this.focusNode,
    this.labelText,
    this.hintText,
    this.helperText,
    this.errorText,
    this.required = false,
    this.isNew = false,
    this.leading,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.textInputAction,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.onSaved,
    this.validator,
    this.autovalidateMode,
    this.style,
    this.hintStyle,
    this.labelStyle,
    this.helperStyle,
    this.buttonStyle,
    this.semanticLabel,
  });

  /// Lets you read and change the password. Without one, the field has its own.
  final TextEditingController? controller;

  /// Lets you give the field the focus.
  final FocusNode? focusNode;

  /// What the field is about. It is above the field.
  final String? labelText;

  /// What is in the field while it is empty.
  final String? hintText;

  /// What helps to fill it in, such as what a password needs. It is below the
  /// field.
  final String? helperText;

  /// What is wrong. This also wins against the [validator].
  final String? errorText;

  /// Whether it has to be filled in. Then the label has an asterisk, and a
  /// screen reader says it. The [validator] still has to check it.
  final bool required;

  /// Whether somebody chooses a new password here. Then the device suggests one
  /// and saves it. Otherwise, it fills in the one that it knows.
  final bool isNew;

  /// What is in the box before the password, such as an [Icon].
  final Widget? leading;

  /// Whether the field can be used.
  final bool enabled;

  /// Whether the password can be shown and copied, but not changed.
  final bool readOnly;

  /// Whether the field has the focus at the start.
  final bool autofocus;

  /// Which key a phone shows in place of the enter key.
  final TextInputAction? textInputAction;

  /// Called with the password each time that somebody has changed it.
  final ValueChanged<String>? onChanged;

  /// Called for the enter key, before [onSubmitted]. Without this, the keyboard
  /// of a phone closes then, or the next field gets the focus.
  final VoidCallback? onEditingComplete;

  /// Called with the password for the enter key.
  final ValueChanged<String>? onSubmitted;

  /// Called with the password when the form is saved.
  final FormFieldSetter<String>? onSaved;

  /// Finds out what is wrong with the password, or returns null.
  final FormFieldValidator<String>? validator;

  /// When the [validator] is called. Otherwise, the form decides that.
  final AutovalidateMode? autovalidateMode;

  /// What the box around the password looks like, on top of
  /// [StyledThemeData.textField].
  final Style? style;

  /// What the hint looks like, on top of [StyledThemeData.fieldHint].
  final Style? hintStyle;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper]. An error is in the state
  /// [WidgetState.error].
  final Style? helperStyle;

  /// What the button that shows the password looks like, on top of
  /// [StyledThemeData.innerButton].
  final Style? buttonStyle;

  /// What a screen reader calls the field, if there is no [labelText].
  final String? semanticLabel;

  @override
  State<StyledPasswordField> createState() => _StyledPasswordFieldState();
}

class _StyledPasswordFieldState extends State<StyledPasswordField> {
  FocusNode? _ownNode;
  FocusNode get _node =>
      widget.focusNode ??
      (_ownNode ??= FocusNode(debugLabel: 'StyledPasswordField'));

  @override
  void didUpdateWidget(StyledPasswordField oldWidget) {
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
  Widget build(BuildContext context) => RawPasswordReveal(
    focusNode: _node,
    builder: (context, password) => StyledTextField(
      controller: widget.controller,
      focusNode: _node,
      labelText: widget.labelText,
      hintText: widget.hintText,
      helperText: widget.helperText,
      errorText: widget.errorText,
      required: widget.required,
      leading: widget.leading,
      trailing: InnerButtons([
        InnerButton(
          canGrow: true,
          icon: OneOf(
            password.obscured ? 0 : 1,
            motion: BaseLook.of(context).motion,
            children: const [
              StyledGlyph(RawGlyph.reveal),
              StyledGlyph(RawGlyph.conceal),
            ],
          ),
          semanticLabel: password.toggleLabel,
          onPressed: widget.enabled ? password.toggle : null,
          style: widget.buttonStyle,
        ),
      ]),
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      obscureText: password.obscured,
      autofocus: widget.autofocus,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.textInputAction,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      onChanged: widget.onChanged,
      onEditingComplete: widget.onEditingComplete,
      onSubmitted: widget.onSubmitted,
      onSaved: widget.onSaved,
      validator: widget.validator,
      autovalidateMode: widget.autovalidateMode,
      style: widget.style,
      hintStyle: widget.hintStyle,
      labelStyle: widget.labelStyle,
      helperStyle: widget.helperStyle,
      semanticLabel: widget.semanticLabel,
    ),
  );
}
