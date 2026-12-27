import 'dart:collection';

import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/components/select.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/field_input.dart';
import 'package:animated_styled_ui/src/floating_list.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/option_finder.dart';
import 'package:animated_styled_ui/src/option_list.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A text field with a list of options, which gets shorter while somebody
/// types.
///
/// ```dart
/// StyledCombobox(
///   labelText: 'City',
///   options: const {'lim': 'Lima', 'lis': 'Lisbon', 'osl': 'Oslo'},
///   value: city,
///   onChanged: (city) => setState(() => this.city = city),
/// )
/// ```
///
/// If only a server knows all options, give it a [search]. While it waits for
/// an answer, it shows a spinner, and if there is none, a way to try again.
/// Then the [options] are only what there is to see before somebody types:
///
/// ```dart
/// StyledCombobox(
///   labelText: 'Assigned to',
///   options: {for (final person in team) person: person.name},
///   search: (text) async => {
///     for (final person in await server.findPeople(text)) person: person.name,
///   },
///   value: person,
///   onChanged: (person) => setState(() => this.person = person),
/// )
/// ```
///
/// If somebody types something else and leaves the field, it goes back to the
/// chosen option. For a text that can be anything, use a `StyledTextField`. For
/// a few options, a [StyledSelect] needs no keyboard.
///
/// In a form, put it in a [RawFormField], like a [StyledSelect].
///
/// It is as wide as it can be. With [Style.width], you can limit that. In a
/// [Row], put it in an [Expanded].
class StyledCombobox<T extends Object> extends StatefulWidget {
  /// Creates a text field with options.
  const StyledCombobox({
    super.key,
    this.options = const {},
    this.search,
    required this.value,
    required this.onChanged,
    this.isOptionEnabled,
    this.itemBuilder,
    this.labelText,
    this.hintText,
    this.helperText,
    this.errorText,
    this.required = false,
    this.leading,
    this.autofocus = false,
    this.style,
    this.hintStyle,
    this.labelStyle,
    this.helperStyle,
    this.buttonStyle,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.focusNode,
  });

  /// The options, and what each one is called.
  ///
  /// With a [search], these are the ones to see before somebody types, such as
  /// the last ones that somebody has chosen.
  final Map<T, String> options;

  /// Finds the options for a text on a server, and what each one is called.
  /// This is called after somebody has stopped typing for a moment.
  final Future<Map<T, String>> Function(String text)? search;

  /// The chosen option, or null.
  final T? value;

  /// Called when somebody chooses an option, or with null when somebody clears
  /// the field. Without it, the field is disabled.
  final ValueChanged<T?>? onChanged;

  /// Whether somebody can choose an option. Without it, that is always so.
  final bool Function(T option)? isOptionEnabled;

  /// Builds what is in the row of an option, if that is more than its text.
  final Widget Function(BuildContext context, T option)? itemBuilder;

  /// What the field is about. It is above the box.
  final String? labelText;

  /// What is in the field while it is empty.
  final String? hintText;

  /// What helps to choose. It is below the box.
  final String? helperText;

  /// What is wrong. Then this replaces the [helperText].
  final String? errorText;

  /// Whether something has to be chosen. Then the label has an asterisk, and a
  /// screen reader says it.
  final bool required;

  /// What is at the start of the box, such as an [Icon].
  final Widget? leading;

  /// Whether the field has the focus at the start. This also opens its list.
  final bool autofocus;

  /// What the box around the text looks like, on top of
  /// [StyledThemeData.textField]. Its [Style.textStyle] is that of the text.
  final Style? style;

  /// What the hint looks like, on top of [StyledThemeData.fieldHint]. A list
  /// without any options says so in the same letters.
  final Style? hintStyle;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper]. If a [search] fails, the list says so in
  /// the same letters.
  final Style? helperStyle;

  /// What the cross that clears the field looks like, and the arrow that opens
  /// the list, on top of [StyledThemeData.innerButton].
  final Style? buttonStyle;

  /// What the box around the options looks like, on top of
  /// [StyledThemeData.menu]. Its [Style.hidden] says how it opens. With a
  /// [Style.maxHeight], a long list scrolls earlier or later.
  final Style? menuStyle;

  /// What each option looks like, on top of [StyledThemeData.menuItem]. The
  /// chosen one is in the state [WidgetState.selected], and the one that the
  /// enter key takes is in the state [WidgetState.focused].
  final Style? itemStyle;

  /// What a screen reader calls the field, if there is no [labelText].
  final String? semanticLabel;

  /// Lets you give the field the focus.
  final FocusNode? focusNode;

  @override
  State<StyledCombobox<T>> createState() => _StyledComboboxState<T>();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<T>('value', value))
      ..add(IntProperty('options', options.length))
      ..add(FlagProperty('search', value: search != null, ifTrue: 'search'))
      ..add(StringProperty('labelText', labelText, defaultValue: null))
      ..add(StringProperty('errorText', errorText, defaultValue: null));
  }
}

class _StyledComboboxState<T extends Object> extends State<StyledCombobox<T>>
    with FieldInputState, OptionFinder<T, StyledCombobox<T>> {
  @override
  TextEditingController? controllerOf(StyledCombobox<T> field) => null;

  @override
  FocusNode? focusNodeOf(StyledCombobox<T> field) => field.focusNode;

  @override
  Map<T, String> optionsOf(StyledCombobox<T> field) => field.options;

  @override
  OptionSearch<T>? searchOf(StyledCombobox<T> field) => field.search;

  @override
  bool isChosen(T option) => option == widget.value;

  @override
  Iterable<T> get options => _options;
  late final _options = _Options(
    () => widget.options,
    // The name of what is chosen already is nothing that somebody looks for.
    () => controller.text.trim().isNotEmpty && controller.text != _valueText,
  );

  final _listKey = GlobalKey<FloatingListState>();
  FloatingListState? get _list => _listKey.currentState;

  @override
  void closeList() => _list?.close();

  /// What the chosen option is called.
  String get _valueText => switch (widget.value) {
    final value? => _textOf(value),
    null => '',
  };
  String _textOf(T option) => nameOf(option) ?? '$option';

  /// The same when this was built for the last time.
  late String _shown = _valueText;

  @override
  String get firstText => _shown;

  FocusNode? _heardNode;

  void _hearFocus() {
    if (focusNode == _heardNode) return;
    _heardNode?.removeListener(_onFocus);
    _heardNode = focusNode..addListener(_onFocus);
  }

  @override
  void initState() {
    super.initState();
    controller.addListener(_onText);
    _hearFocus();
  }

  @override
  void didUpdateWidget(StyledCombobox<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _hearFocus();
    final text = _valueText;
    if (text == _shown) return;
    _shown = text;
    if (text != controller.text) _write(text);
  }

  @override
  void dispose() {
    _heardNode?.removeListener(_onFocus);
    super.dispose();
  }

  /// Puts another text into the field. If that has the focus, ui_core opens the
  /// list for this, but nobody has typed anything.
  void _write(String text) {
    final canStay = !focusNode.hasFocus || (_list?.isOpen ?? false);
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    if (canStay) return;
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      if (mounted) closeList();
    });
  }

  late String _text = firstText;

  /// Whether the app has heard already what this text means. It can do many
  /// things then, for example go to the next field, before the field gets its
  /// new value.
  bool _isTold = false;

  void _tell(T option) {
    _isTold = true;
    widget.onChanged?.call(option);
  }

  void _onText() {
    final before = _text;
    _text = controller.text;
    if (_text != before) _isTold = false;
    if (_text.isEmpty && before.isNotEmpty && focusNode.hasFocus) {
      if (widget.value != null) widget.onChanged?.call(null);
    }
  }

  void _onFocus() {
    if (focusNode.hasFocus || !isAppInFront || _isTold) return;
    if (controller.text == _valueText) return;
    // Whoever has typed all of a name doesn't have to choose it, too.
    final option = optionCalled(controller.text);
    if (option != null && option != widget.value && _isEnabled(option)) {
      _tell(option);
    }
    // Not every app takes every option, and not every text is one.
    _write(_valueText);
  }

  bool _isEnabled(T option) => widget.isOptionEnabled?.call(option) ?? true;

  void _onSelected(T option) {
    _tell(option);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.value != option) {
        // Not every app takes every option.
        _write(_valueText);
      } else if (widget.search != null) {
        // ui_core only forgets what a server has found if something moves.
        final value = controller.value;
        controller
          ..selection = const TextSelection.collapsed(offset: 0)
          ..value = value;
      }
      _leaveOnPhone();
      _list?.bringCursorBack();
    });
  }

  /// Somebody with a finger is done with the field after a choice. So the
  /// keyboard of the phone goes away. With other keys, the focus stays.
  void _leaveOnPhone() {
    if (FocusManager.instance.highlightMode == FocusHighlightMode.touch) {
      focusNode.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.value == null || nameOf(widget.value!) != null,
      'The value of this StyledCombobox is ${widget.value}, but there is no '
      'such option. With a search, the options have to say what it is called.',
    );
    final base = BaseLook.of(context);
    final isEnabled = widget.onChanged != null;
    final isWrong =
        widget.errorText != null || RawInputDecorator.isErrorOf(context);
    final states = statesOf(isEnabled: isEnabled, isWrong: isWrong);
    final look = lookOf(
      context,
      base: base,
      plain: plainField(base, isWrong: isWrong),
      kind: (theme) => theme.fields,
      part: (theme) => theme.textField,
      own: widget.style,
      states: states,
    );
    final onClear =
        isEnabled && focusNode.hasFocus && controller.text.isNotEmpty
        ? controller.clear
        : null;
    final hasOptions = widget.search == null || widget.options.isNotEmpty;
    return Place(
      look: look,
      usualWidth: Place.fieldWidth,
      child: ListStatus(
        isSearching: isSearching,
        child: StyledField(
          labelText: widget.labelText,
          helperText: widget.helperText,
          errorText: widget.errorText,
          required: widget.required,
          enabled: isEnabled,
          focusNode: focusNode,
          labelStyle: widget.labelStyle,
          helperStyle: widget.helperStyle,
          semanticLabel: widget.semanticLabel,
          child: FloatingList(
            key: _listKey,
            look: (context, side) =>
                optionsLook(context, side: side, own: widget.menuStyle),
            isWaiting: isWaiting,
            onClosed: stopSearching,
            builder: (context, list) => RawCombobox<T>(
              options: options,
              search: search,
              value: widget.value,
              onSelected: _onSelected,
              isOptionEnabled: widget.isOptionEnabled,
              displayStringForOption: _textOf,
              highlightFollowsPointer: true,
              controller: controller,
              focusNode: focusNode,
              semanticLabel: widget.semanticLabel ?? widget.labelText,
              optionsMaxHeight:
                  optionsLook(
                    context,
                    side: null,
                    own: widget.menuStyle,
                  ).maxHeight ??
                  300,
              surfaceBuilder: list.buildSurface,
              optionBuilder: (context, option, states) => OptionRow(
                states: states,
                style: widget.itemStyle,
                child:
                    widget.itemBuilder?.call(context, option) ??
                    Text(_textOf(option)),
              ),
              emptyBuilder: (context) => OptionsNote(
                noteIn(context),
                itemStyle: widget.itemStyle,
                style: widget.hintStyle,
              ),
              errorBuilder: search == null
                  ? null
                  : (context, error) => OptionsError(
                      error,
                      itemStyle: widget.itemStyle,
                      noteStyle: widget.helperStyle,
                    ),
              fieldBuilder: (context, field) {
                final isOpen = field.isOpen && !isWaiting;
                final waits = field.isOpen && isSearching;
                return ListField(
                  list: list,
                  controller: controller,
                  focusNode: focusNode,
                  isOpen: isOpen,
                  canOpen: isEnabled && hasOptions,
                  canTake: !waits,
                  onClear: onClear,
                  child: FieldInput(
                    look: look,
                    states: states,
                    statesController: statesController,
                    controller: controller,
                    focusNode: focusNode,
                    hintText: widget.hintText,
                    hintStyle: widget.hintStyle,
                    enabled: isEnabled,
                    autofocus: widget.autofocus,
                    // A name isn't in the dictionary of a phone.
                    autocorrect: false,
                    onTap: list.open,
                    onEditingComplete: () {
                      if (waits) return;
                      field.submit();
                      _leaveOnPhone();
                    },
                    builder: (input) => FieldBox(
                      look: look,
                      states: states,
                      leading: widget.leading,
                      trailing: ListButtons(
                        onClear: onClear,
                        onToggle: isEnabled
                            ? () => list.toggle(focusNode)
                            : null,
                        isOpen: isOpen,
                        canOpen: hasOptions,
                        isSearching: waits,
                        style: widget.buttonStyle,
                      ),
                      child: input,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The options that a [StyledCombobox] has at the moment.
class _Options<T> extends IterableBase<T> {
  _Options(this._now, this._isLooking);

  final Map<T, String> Function() _now;
  final bool Function() _isLooking;

  @override
  Iterator<T> get iterator => _now().keys.iterator;

  @override
  Iterable<T> where(bool Function(T option) test) =>
      _Fitting(_now, _isLooking, test);
}

/// Those of them that fit a text, as long as somebody looks for it.
///
/// ui_core keeps them, also after somebody has chosen one, or the app has
/// changed something. And it goes through all of them each time that it builds
/// its list. With thousands of options, that would take too long. So this only
/// looks again if there are other options.
class _Fitting<T> extends IterableBase<T> {
  _Fitting(this._now, this._isLooking, this._test);

  final Map<T, String> Function() _now;
  final bool Function() _isLooking;
  final bool Function(T option) _test;

  Map<T, String>? _before;
  bool _wasLooking = false;
  int _count = 0;
  List<T> _found = const [];

  List<T> get _all {
    final now = _now(), isLooking = _isLooking();
    if (!identical(now, _before) ||
        now.length != _count ||
        isLooking != _wasLooking) {
      _before = now;
      _count = now.length;
      _wasLooking = isLooking;
      _found = [
        for (final option in now.keys)
          if (!isLooking || _test(option)) option,
      ];
    }
    return _found;
  }

  @override
  Iterator<T> get iterator => _all.iterator;

  @override
  int get length => _all.length;

  @override
  T elementAt(int index) => _all[index];
}
