import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/field_input.dart';
import 'package:animated_styled_ui/src/form_text.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field for text, with a label, a hint, and a help or an error.
///
/// ```dart
/// StyledTextField(
///   labelText: 'Email',
///   hintText: 'you@example.com',
///   keyboardType: TextInputType.emailAddress,
///   validator: (email) => email!.contains('@') ? null : 'This has no @.',
///   onSaved: (email) => this.email = email,
///   style: const Style(focused: Style(color: Color(0xFFEEF2FF))),
/// )
/// ```
///
/// For a password, a search or a number, there are a `StyledPasswordField`, a
/// `StyledSearchField` and a `StyledNumberField`.
///
/// In a [RawForm] or in Flutter's [Form], it is a [FormField] like any other,
/// so there is no second class for that. The parameters have the names that you
/// know from Flutter.
///
/// It is as wide as it can be. With [Style.width], you can limit that. In a
/// [Row], put it in an [Expanded].
class StyledTextField extends StatefulWidget {
  /// Creates a field for text.
  const StyledTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.labelText,
    this.hintText,
    this.suggestion,
    this.helperText,
    this.errorText,
    this.required = false,
    this.leading,
    this.trailing,
    this.prefixText,
    this.suffixText,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.autofocus = false,
    this.minLines,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect,
    this.enableSuggestions = true,
    this.autofillHints = const [],
    this.inputFormatters,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.onTap,
    this.onTapOutside,
    this.onSaved,
    this.validator,
    this.autovalidateMode,
    this.style,
    this.hintStyle,
    this.addOnStyle,
    this.labelStyle,
    this.helperStyle,
    this.semanticLabel,
  }) : assert(
         controller == null || initialValue == null,
         'With a controller, the text at the start is that of the controller.',
       );

  /// Lets you read and change the text. Without one, the field has its own.
  final TextEditingController? controller;

  /// The text at the start, if there is no [controller].
  final String? initialValue;

  /// Lets you give the field the focus.
  final FocusNode? focusNode;

  /// What the field is about. It is above the field.
  final String? labelText;

  /// What is in the field while it is empty, such as an example.
  final String? hintText;

  /// How the text could go on. This is all of it, with what is already there,
  /// such as "See you on Monday" while somebody has typed "See you".
  ///
  /// The rest of it is behind the cursor, and looks like a hint. The tab key
  /// takes it, and so does a tap on the small key beside it. If the text is
  /// different, or if all of it is longer than the [maxLength], there is nothing.
  final String? suggestion;

  /// What helps to fill it in. It is below the field.
  final String? helperText;

  /// What is wrong. This also wins against the [validator]. In a form, you only
  /// need it for what a server finds out.
  final String? errorText;

  /// Whether it has to be filled in. Then the label has an asterisk, and a
  /// screen reader says it. The [validator] still has to check it.
  final bool required;

  /// What is in the box before and after the text, such as an [Icon].
  final Widget? leading, trailing;

  /// A short text before and after what somebody types, such as "https://" or
  /// "kg". It is always there, but it is not part of the text.
  final String? prefixText, suffixText;

  /// Whether the field can be used.
  final bool enabled;

  /// Whether the text can be selected, but not changed.
  final bool readOnly;

  /// Whether the text is hidden, as for a password.
  final bool obscureText;

  /// Whether the field has the focus at the start.
  final bool autofocus;

  /// How many lines there are at least and at most. With null for [maxLines],
  /// the field gets higher with the text.
  final int? minLines, maxLines;

  /// How many characters the text can have. The field doesn't show how many are
  /// left, so the [helperText] should say this.
  final int? maxLength;

  /// Which keyboard a phone shows.
  final TextInputType? keyboardType;

  /// Which key a phone shows in place of the enter key.
  final TextInputAction? textInputAction;

  /// Which letters a phone makes large.
  final TextCapitalization textCapitalization;

  /// Whether a phone corrects the text, and also makes "nicer" quotes and dashes
  /// of those that somebody types. Null is what the device does otherwise.
  final bool? autocorrect;

  /// Whether a phone suggests words.
  final bool enableSuggestions;

  /// What the device can fill in here, see [AutofillHints].
  final Iterable<String> autofillHints;

  /// What changes the text while somebody types.
  final List<TextInputFormatter>? inputFormatters;

  /// Called with the text each time that somebody has changed it.
  final ValueChanged<String>? onChanged;

  /// Called for the enter key, before [onSubmitted]. Without this, the keyboard
  /// of a phone closes then, or the next field gets the focus.
  final VoidCallback? onEditingComplete;

  /// Called with the text for the enter key.
  final ValueChanged<String>? onSubmitted;

  /// Called for a tap on the field.
  final VoidCallback? onTap;

  /// Called for a tap beside the field while it has the focus. Without this,
  /// the field loses the focus on a computer, and keeps it on a phone.
  final TapRegionCallback? onTapOutside;

  /// Called with the text when the form is saved.
  final FormFieldSetter<String>? onSaved;

  /// Finds out what is wrong with the text, or returns null.
  final FormFieldValidator<String>? validator;

  /// When the [validator] is called. Otherwise, the form decides that.
  final AutovalidateMode? autovalidateMode;

  /// What the box around the text looks like, on top of
  /// [StyledThemeData.textField]. Its [Style.textStyle] is that of the text.
  final Style? style;

  /// What the hint looks like, on top of [StyledThemeData.fieldHint].
  final Style? hintStyle;

  /// What the [prefixText] and the [suffixText] look like, on top of
  /// [StyledThemeData.fieldAddOn].
  final Style? addOnStyle;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel]. It has
  /// the same states as the box.
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper]. An error is in the state
  /// [WidgetState.error].
  final Style? helperStyle;

  /// What a screen reader calls the field, if there is no [labelText].
  final String? semanticLabel;

  @override
  State<StyledTextField> createState() => _StyledTextFieldState();
}

class _StyledTextFieldState extends State<StyledTextField>
    with FieldInputState {
  @override
  TextEditingController? controllerOf(StyledTextField field) =>
      field.controller;

  @override
  FocusNode? focusNodeOf(StyledTextField field) => field.focusNode;

  @override
  late final String firstText =
      widget.controller?.text ?? widget.initialValue ?? '';

  @override
  Widget build(BuildContext context) => FormText(
    controller: controller,
    onChanged: widget.onChanged,
    focusNode: focusNode,
    initialValue: firstText,
    validator: widget.validator,
    onSaved: widget.onSaved,
    autovalidateMode: widget.autovalidateMode,
    enabled: widget.enabled,
    forceErrorText: widget.errorText,
    builder: (form) => _build(form.context, form.errorText),
  );

  Widget _build(BuildContext context, String? errorText) {
    final base = BaseLook.of(context);
    final isWrong = errorText != null || RawInputDecorator.isErrorOf(context);
    final states = statesOf(isEnabled: widget.enabled, isWrong: isWrong);
    final look = lookOf(
      context,
      base: base,
      plain: plainField(base, isWrong: isWrong),
      kind: (theme) => theme.fields,
      part: (theme) => theme.textField,
      own: widget.style,
      states: states,
    );
    return Place(
      look: look,
      usualWidth: Place.fieldWidth,
      child: StyledField(
        labelText: widget.labelText,
        helperText: widget.helperText,
        errorText: errorText,
        required: widget.required,
        enabled: widget.enabled,
        focusNode: focusNode,
        labelStyle: widget.labelStyle,
        helperStyle: widget.helperStyle,
        semanticLabel: widget.semanticLabel,
        child: FieldInput(
          look: look,
          states: states,
          statesController: statesController,
          controller: controller,
          focusNode: focusNode,
          hintText: widget.hintText,
          suggestion: widget.suggestion,
          prefixText: widget.prefixText,
          suffixText: widget.suffixText,
          hintStyle: widget.hintStyle,
          addOnStyle: widget.addOnStyle,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          obscureText: widget.obscureText,
          autofocus: widget.autofocus,
          minLines: widget.minLines,
          maxLines: widget.maxLines,
          maxLength: widget.maxLength,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          autocorrect: widget.autocorrect,
          enableSuggestions: widget.enableSuggestions,
          autofillHints: widget.autofillHints,
          inputFormatters: widget.inputFormatters,
          onChanged: widget.onChanged,
          onEditingComplete: widget.onEditingComplete,
          onSubmitted: widget.onSubmitted,
          onTap: widget.onTap,
          onTapOutside: widget.onTapOutside,
          builder: (input) => FieldBox(
            look: look,
            states: states,
            leading: widget.leading,
            trailing: widget.trailing,
            isOneLine: widget.maxLines == 1,
            child: input,
          ),
        ),
      ),
    );
  }
}
