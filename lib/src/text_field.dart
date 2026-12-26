import 'package:animated_styled_ui/src/field.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/scheduler.dart';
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
/// A button in [trailing] can show a password:
///
/// ```dart
/// StyledTextField(
///   labelText: 'Password',
///   obscureText: isHidden,
///   trailing: StyledButton.plain(
///     onPressed: () => setState(() => isHidden = !isHidden),
///     semanticLabel: isHidden ? 'Show the password' : 'Hide the password',
///     child: Icon(isHidden ? Icons.visibility : Icons.visibility_off),
///   ),
/// )
/// ```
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
    this.helperText,
    this.errorText,
    this.isRequired = false,
    this.leading,
    this.trailing,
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

  /// What helps to fill it in. It is below the field.
  final String? helperText;

  /// What is wrong. This also wins against the [validator]. In a form, you only
  /// need it for what a server finds out.
  final String? errorText;

  /// Whether it has to be filled in. Then the label has an asterisk, and a
  /// screen reader says it. The [validator] still has to check it.
  final bool isRequired;

  /// What is in the box before and after the text, such as an [Icon].
  final Widget? leading, trailing;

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

  /// Whether a phone corrects the text. Null is what the device does otherwise.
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

class _StyledTextFieldState extends State<StyledTextField> {
  late final String _firstText =
      widget.controller?.text ?? widget.initialValue ?? '';
  TextEditingController? _ownController;
  TextEditingController get _controller =>
      widget.controller ??
      (_ownController ??= TextEditingController(text: _firstText));

  FocusNode? _ownNode;
  FocusNode get _node =>
      widget.focusNode ??
      (_ownNode ??= FocusNode(debugLabel: 'StyledTextField'));

  late final _states = WidgetStatesController()..addListener(_onStates);

  void _onStates() {
    // What changes while this is built is known already.
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase != SchedulerPhase.persistentCallbacks) setState(() {});
  }

  @override
  void didUpdateWidget(StyledTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != null && widget.controller == null) {
      _ownController = TextEditingController.fromValue(
        oldWidget.controller!.value,
      );
    } else if (oldWidget.controller == null && widget.controller != null) {
      _ownController?.dispose();
      _ownController = null;
    }
    if (oldWidget.focusNode == null && widget.focusNode != null) {
      _ownNode?.dispose();
      _ownNode = null;
    }
  }

  @override
  void dispose() {
    _ownController?.dispose();
    _ownNode?.dispose();
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _TextFormField(
    controller: _controller,
    onChanged: widget.onChanged,
    focusNode: _node,
    initialValue: _firstText,
    validator: widget.validator,
    onSaved: widget.onSaved,
    autovalidateMode: widget.autovalidateMode,
    enabled: widget.enabled,
    forceErrorText: widget.errorText,
    builder: (form) => _build(form.context, form.errorText),
  );

  Widget _build(BuildContext context, String? errorText) {
    final base = BaseLook.of(context);
    final known = _states.value;
    final states = {
      if (!widget.enabled)
        WidgetState.disabled
      else ...{
        if (known.contains(WidgetState.hovered)) WidgetState.hovered,
        if (known.contains(WidgetState.focused)) WidgetState.focused,
      },
      if (errorText != null || RawInputDecorator.isErrorOf(context))
        WidgetState.error,
    };
    final look = lookOf(
      context,
      base: base,
      plain: plainField(base, isWrong: states.contains(WidgetState.error)),
      part: (theme) => theme.textField,
      own: widget.style,
      states: states,
    );
    final isOneLine = widget.maxLines == 1, inBox = base.inside(look);
    final EdgeInsets(:left, :top, :right, :bottom) = paddingOf(context, look);
    return Place(
      look: look,
      usualWidth: Place.fieldWidth,
      child: StyledField(
        labelText: widget.labelText,
        helperText: widget.helperText,
        errorText: errorText,
        isRequired: widget.isRequired,
        enabled: widget.enabled,
        focusNode: _node,
        labelStyle: widget.labelStyle,
        helperStyle: widget.helperStyle,
        semanticLabel: widget.semanticLabel,
        // The text doesn't take its style from the box that it is in, so this
        // is around it.
        child: StyledContainer.controlled(
          states: states,
          style: Style(textStyle: look.textStyle, motion: look.motion),
          child: RawTextField(
            controller: _controller,
            focusNode: _node,
            statesController: _states,
            hintText: widget.hintText,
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
            textAlign: look.textAlign ?? TextAlign.start,
            cursorColor: inBox.accentLine,
            cursorErrorColor: base.error,
            selectionColor: inBox.accentLine.withValues(alpha: 0.3),
            builder: (context, field) => Part(
              // What is beside a single line can be as high as the box. So the
              // space above and below is only around the text.
              look: lookInside(look, isWide: true).merge(
                isOneLine
                    ? Style(
                        padding: EdgeInsets.only(left: left, right: right),
                      )
                    : null,
              ),
              states: states,
              child: IconsLikeText(
                child: Row(
                  crossAxisAlignment: isOneLine
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    ?_beside(widget.leading),
                    Expanded(
                      child: StyledContainer.controlled(
                        states: states,
                        style: Style(
                          padding: isOneLine
                              ? EdgeInsets.only(top: top, bottom: bottom)
                              : EdgeInsets.zero,
                          motion: look.motion,
                        ),
                        child: RawTextFieldHint(
                          field: field,
                          hint: Part(
                            look: lookOf(
                              context,
                              base: inBox,
                              plain: plainHint(inBox),
                              part: (theme) => theme.fieldHint,
                              own: widget.hintStyle,
                              states: states,
                            ),
                            states: states,
                            child: Text(widget.hintText ?? ''),
                          ),
                        ),
                      ),
                    ),
                    ?_beside(widget.trailing),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Something beside the text. If it does something, a screen reader takes it
/// for another control, so the text field keeps its name.
Widget? _beside(Widget? child) =>
    child == null ? null : Semantics(container: true, child: child);

/// Tells the form what is typed, and puts the first text back if it is reset.
class _TextFormField extends RawFormField<String> {
  _TextFormField({
    required this.controller,
    required this.onChanged,
    required super.focusNode,
    required super.initialValue,
    required super.validator,
    required super.onSaved,
    required super.autovalidateMode,
    required super.enabled,
    required super.forceErrorText,
    required super.builder,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  FormFieldState<String> createState() => _TextFormFieldState();
}

class _TextFormFieldState extends FormFieldState<String> {
  _TextFormField get _field => widget as _TextFormField;

  void _onText() {
    if (value != _field.controller.text) didChange(_field.controller.text);
  }

  @override
  void initState() {
    super.initState();
    _field.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(_TextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == _field.controller) return;
    oldWidget.controller.removeListener(_onText);
    _field.controller.addListener(_onText);
    setValue(_field.controller.text);
  }

  @override
  void dispose() {
    _field.controller.removeListener(_onText);
    super.dispose();
  }

  @override
  void reset() {
    _field.controller.text = widget.initialValue ?? '';
    super.reset();
    _field.onChanged?.call(_field.controller.text);
  }
}
