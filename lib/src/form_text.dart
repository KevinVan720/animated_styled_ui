import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field for text in a form. It tells the form what is typed, and puts the
/// first text back if the form is reset.
class FormText extends RawFormField<String> {
  /// Creates the part of a field that is about its form.
  FormText({
    super.key,
    required this.controller,
    this.onChanged,
    required super.focusNode,
    required super.initialValue,
    required super.validator,
    required super.onSaved,
    required super.autovalidateMode,
    required super.enabled,
    required super.forceErrorText,
    required super.builder,
  });

  /// Has the text.
  final TextEditingController controller;

  /// Called with the first text after a reset, if nobody hears about that
  /// otherwise.
  final ValueChanged<String>? onChanged;

  @override
  FormFieldState<String> createState() => _FormTextState();
}

class _FormTextState extends FormFieldState<String> {
  FormText get _field => widget as FormText;

  void _onText() {
    if (value != _field.controller.text) didChange(_field.controller.text);
  }

  @override
  void initState() {
    super.initState();
    _field.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(FormText oldWidget) {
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
