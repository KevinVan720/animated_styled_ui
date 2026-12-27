import 'dart:async';
import 'dart:collection';
import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/components/chip.dart';
import 'package:animated_styled_ui/src/components/combobox.dart';
import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/components/select.dart';
import 'package:animated_styled_ui/src/components/tag.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/field_input.dart';
import 'package:animated_styled_ui/src/floating_list.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/in_lines.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/option_finder.dart';
import 'package:animated_styled_ui/src/option_list.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A text field for more than one option. The chosen ones are in it as tags,
/// each with a cross that removes it.
///
/// ```dart
/// StyledMultiSelect(
///   labelText: 'Labels',
///   options: const {'bug': 'Bug', 'docs': 'Docs', 'idea': 'Idea'},
///   values: labels,
///   onChanged: (labels) => setState(() => this.labels = labels),
/// )
/// ```
///
/// Its list stays open, so that somebody can go on. The chosen options have a
/// check mark there, and a second tap takes one back. In the empty field, the
/// backspace key removes the last tag.
///
/// If somebody can also write what is not in the list, such as a new label or
/// an email address, give it an [onCreate]:
///
/// ```dart
/// StyledMultiSelect(
///   labelText: 'Invite',
///   values: addresses,
///   onChanged: (addresses) => setState(() => this.addresses = addresses),
///   onCreate: (text) => text.contains('@') ? text : null,
/// )
/// ```
///
/// If only a server knows all options, give it a [search], like a
/// [StyledCombobox].
///
/// For a few options that can all be on the page, use a `StyledCheckboxGroup`.
/// For only one of them, use a [StyledSelect] or a [StyledCombobox].
///
/// In a form, put it in a [RawFormField], like a [StyledSelect].
///
/// It is as wide as it can be. With [Style.width], you can limit that. In a
/// [Row], put it in an [Expanded].
class StyledMultiSelect<T extends Object> extends StatefulWidget {
  /// Creates a text field for more than one option.
  const StyledMultiSelect({
    super.key,
    this.options = const {},
    this.search,
    required this.values,
    required this.onChanged,
    this.onCreate,
    this.maxValues,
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
    this.tagStyle,
    this.buttonStyle,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.focusNode,
  });

  /// The options, and what each one is called.
  ///
  /// With a [search], these are the ones to see before somebody types. The
  /// chosen ones have to be in there, too, so that they have a name.
  final Map<T, String> options;

  /// Finds the options for a text on a server, and what each one is called.
  /// This is called after somebody has stopped typing for a moment.
  final Future<Map<T, String>> Function(String text)? search;

  /// The chosen options. Their tags are in the same order.
  final Set<T> values;

  /// Called with all chosen options when somebody chooses or removes one.
  /// Without it, the field is disabled.
  final ValueChanged<Set<T>>? onChanged;

  /// Makes a value of a text that is not in the list, or returns null if that
  /// is not possible. The enter key and a comma end a text.
  ///
  /// The tag has the same text, until the [options] have another name for it.
  final T? Function(String text)? onCreate;

  /// How many options somebody can choose. Then nobody can choose any others
  /// until one of them is gone.
  final int? maxValues;

  /// Whether somebody can choose or remove an option. Without it, that is
  /// always so.
  final bool Function(T option)? isOptionEnabled;

  /// Builds what is in the row of an option, if that is more than its text.
  final Widget Function(BuildContext context, T option)? itemBuilder;

  /// What the field is about. It is above the box.
  final String? labelText;

  /// What is in the field while nothing is chosen.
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

  /// What the box around the tags looks like, on top of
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

  /// What each tag looks like, on top of [StyledThemeData.tag]. The one that a
  /// key would remove is in the state [WidgetState.focused].
  final Style? tagStyle;

  /// What the crosses in the tags and the arrow that opens the list look like,
  /// on top of [StyledThemeData.innerButton].
  final Style? buttonStyle;

  /// What the box around the options looks like, on top of
  /// [StyledThemeData.menu]. Its [Style.hidden] says how it opens. With a
  /// [Style.maxHeight], a long list scrolls earlier or later.
  final Style? menuStyle;

  /// What each option looks like, on top of [StyledThemeData.menuItem]. The
  /// chosen ones are in the state [WidgetState.selected], and the one that the
  /// enter key takes is in the state [WidgetState.focused].
  final Style? itemStyle;

  /// What a screen reader calls the field, if there is no [labelText].
  final String? semanticLabel;

  /// Lets you give the field the focus.
  final FocusNode? focusNode;

  @override
  State<StyledMultiSelect<T>> createState() => _StyledMultiSelectState<T>();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<T>('values', values))
      ..add(IntProperty('options', options.length))
      ..add(IntProperty('maxValues', maxValues, defaultValue: null))
      ..add(FlagProperty('search', value: search != null, ifTrue: 'search'))
      ..add(StringProperty('labelText', labelText, defaultValue: null))
      ..add(StringProperty('errorText', errorText, defaultValue: null));
  }
}

/// Something in the list. For ui_core, this is not the same as the tag of an
/// option, so it doesn't leave out what is chosen already.
@immutable
sealed class _Row {
  const _Row();
}

/// The row of an option.
class _OptionOf<T extends Object> extends _Row {
  const _OptionOf(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      identical(other, this) || other is _OptionOf<T> && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// The row that makes a new value of a text.
class _NewOption extends _Row {
  const _NewOption(this.text);

  final String text;

  @override
  bool operator ==(Object other) => other is _NewOption && other.text == text;

  @override
  int get hashCode => text.hashCode;
}

/// Is in the list if nothing else is. The box says that in its own way.
class _NoOption extends _Row {
  const _NoOption();
}

class _StyledMultiSelectState<T extends Object>
    extends State<StyledMultiSelect<T>>
    with FieldInputState, OptionFinder<T, StyledMultiSelect<T>> {
  @override
  TextEditingController? controllerOf(StyledMultiSelect<T> field) => null;

  @override
  FocusNode? focusNodeOf(StyledMultiSelect<T> field) => field.focusNode;

  @override
  Map<T, String> optionsOf(StyledMultiSelect<T> field) => field.options;

  @override
  OptionSearch<T>? searchOf(StyledMultiSelect<T> field) => field.search;

  @override
  bool isChosen(T option) => widget.values.contains(option);

  final _listKey = GlobalKey<FloatingListState>();
  FloatingListState? get _list => _listKey.currentState;

  @override
  void closeList() => _list?.close();

  /// Whether the text or one of the tags has the focus.
  bool _isInside = false;

  /// Whether a mouse is over the box.
  bool _isOver = false;

  bool get _isEnabled => widget.onChanged != null;

  bool _isFull(Set<T> values) => switch (widget.maxValues) {
    final most? => values.length >= most,
    null => false,
  };

  bool _canChange(T option) => widget.isOptionEnabled?.call(option) ?? true;

  /// What is on a tag, or in a row of the list.
  String _textOf(Object thing) => switch (thing) {
    _OptionOf<T>(:final value) => _nameOf(value),
    _NewOption(:final text) => text,
    _NoOption() => '',
    _ => _nameOf(thing as T),
  };

  String _nameOf(T option) => nameOf(option) ?? '$option';

  // The list.

  /// What somebody can see in the list.
  List<_Row> _shown = const [];

  late final _rows = _Rows<T>(this);

  int _searches = 0;

  Future<List<_Row>> _searchRows(String text) async {
    final number = ++_searches;
    final rows = _rowsFor([
      for (final option in await search!(text)) _OptionOf(option),
    ], text.trim());
    if (number == _searches) _shown = rows;
    return rows;
  }

  /// What is in the list if these [options] fit a [text].
  ///
  /// Whoever types something looks for what is not chosen yet. So that comes
  /// first, and the enter key takes it.
  List<_Row> _rowsFor(List<_OptionOf<T>> options, String text) {
    if (text.isEmpty) return options;
    final canCreate =
        widget.onCreate != null &&
        !_isName(text, options.map(_textOf).followedBy(_tagNames));
    return [
      for (final option in options)
        if (!isChosen(option.value)) option,
      if (canCreate)
        _NewOption(text)
      else if (options.isEmpty)
        const _NoOption(),
      for (final option in options)
        if (isChosen(option.value)) option,
    ];
  }

  Iterable<String> get _tagNames => widget.values.map(_nameOf);

  /// Whether this [text] is one of these [names].
  static bool _isName(String text, Iterable<String> names) =>
      names.any((name) => _isSame(text, name));

  static bool _isSame(String text, String name) =>
      text.trim().toLowerCase() == name.trim().toLowerCase();

  bool _canChoose(Object row) => switch (row) {
    _OptionOf<T>(:final value) =>
      _canChange(value) && (isChosen(value) || !_isFull(widget.values)),
    _NewOption() => !_isFull(widget.values),
    _ => false,
  };

  // What somebody does.

  void _change(Set<T> values) {
    if (setEquals(values, widget.values)) return;
    widget.onChanged?.call(values);
    announce(
      context,
      RawWidgetsLocalizations.of(context).selectedRowCountTitle(values.length),
    );
  }

  void _remove(T value) {
    if (_canChange(value)) _change({...widget.values}..remove(value));
  }

  /// The value that somebody means with this [name], if there is one, and if
  /// there is space for it beside these [values].
  T? _valueCalled(String name, Set<T> values) {
    for (final value in values) {
      if (_isSame(name, _nameOf(value))) return value;
    }
    if (_isFull(values)) return null;
    if (optionCalled(name) case final option?) {
      return _canChange(option) ? option : null;
    }
    // There can be two options with the same name.
    if (_isName(name, widget.options.values)) return null;
    final made = widget.onCreate?.call(name);
    if (made == null || widget.options.containsKey(made) && !_canChange(made)) {
      return null;
    }
    if (nameOf(made) == null) nameIt(made, name);
    return made;
  }

  /// Adds all that somebody means with these [names], and returns the others.
  List<String> _take(Iterable<String> names) {
    final values = {...widget.values}, others = <String>[];
    for (final name in names.map((name) => name.trim())) {
      if (name.isEmpty) continue;
      if (_valueCalled(name, values) case final value?) {
        values.add(value);
      } else {
        others.add(name);
      }
    }
    _change(values);
    return others;
  }

  /// Somebody has chosen something in the list, or a tag is gone.
  void _onChanged(List<Object> things) {
    if (things.whereType<_Row>().firstOrNull case final row?) {
      return _onChosen(row);
    }
    final left = things.cast<T>().toSet();
    widget.values.where((value) => !left.contains(value)).forEach(_remove);
    // The cursor of a screen reader was on it.
    _list?.bringCursorBack();
  }

  /// Whether what is in the field has just been chosen in the list. The app can
  /// do many things then, for example close the page with the field.
  bool _isTold = false;

  void _onChosen(_Row row) {
    _isTold = true;
    var text = '';
    switch (row) {
      case _OptionOf<T>(:final value) when isChosen(value):
        _remove(value);
      case _OptionOf<T>(:final value):
        _change({...widget.values, value});
      case _NewOption(text: final name):
        // Maybe somebody only has to correct it.
        text = _take([name]).join();
      case _:
    }
    // ui_core shows the name in the field and closes the list. Before anybody
    // sees that, the field is ready for the next one.
    scheduleMicrotask(() {
      _isTold = false;
      if (!mounted) return;
      _write(text);
      if (text.isEmpty) return;
      // Later, ui_core also clears the field.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _write(text);
      });
    });
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      if (!mounted) return;
      final before = _shown.takeWhile((other) => other != row);
      _list?.goOn(skip: before.where(_canChoose).length);
    });
  }

  void _write(String text) {
    controller.clear();
    if (text.isEmpty) return;
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// What people use between two names, also in Arabic and Chinese.
  static final _comma = RegExp('[,،，、]');

  /// A comma ends a name, and a text with more of them has several names in it.
  void _onTyped(String text) {
    if (!text.contains(_comma) || !controller.value.composing.isCollapsed) {
      return;
    }
    // There can also be one in a name.
    final typed = text.trim().toLowerCase();
    bool hasIt(_Row row) => _textOf(row).toLowerCase().contains(typed);
    if ((search == null ? _rows : _shown).any(hasIt)) return;
    final names = text.split(_comma);
    // Somebody is still writing this one.
    final last = names.removeLast().trimLeft(), others = _take(names);
    if (others.length < names.length) _write([...others, last].join(', '));
  }

  /// Takes what somebody has typed, as far as that is a value.
  void _takeTyped() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    final isName = optionCalled(text) != null;
    final names = isName ? [text] : text.split(_comma), others = _take(names);
    if (others.length < names.length) _write(others.join(', '));
  }

  /// The enter key, or the one of a phone that says that somebody is done.
  void _submit(RawComboboxField field, {required bool isKey}) {
    if (isSearching) return;
    final searches = _searches;
    if (!isKey && controller.text.trim().isEmpty) return focusNode.unfocus();
    if (field.isOpen && (hasFailed || _shown.any(_canChoose))) {
      field.submit();
      // After an error, this only does something at "Try again".
      if (!hasFailed || searches != _searches) return;
    }
    _takeTyped();
  }

  KeyEventResult _onKey(RawComboboxField field, KeyEvent event) {
    if (event is KeyUpEvent || !controller.value.composing.isCollapsed) {
      return KeyEventResult.ignored;
    }
    final isNew = event is KeyDownEvent, isEmpty = controller.text.isEmpty;
    if (enterKeys.contains(event.logicalKey)) {
      final hasOthers =
          HardwareKeyboard.instance.isShiftPressed || isWithCommand;
      if (hasOthers || isEmpty && !field.isOpen) return KeyEventResult.ignored;
      if (isNew) _submit(field, isKey: true);
      return KeyEventResult.handled;
    }
    final isBack = event.logicalKey == LogicalKeyboardKey.backspace;
    if (!isBack || !isEmpty || widget.values.isEmpty) {
      return KeyEventResult.ignored;
    }
    // Whoever holds the key to clear the text doesn't want to lose the tags.
    if (isNew) _remove(widget.values.last);
    return KeyEventResult.handled;
  }

  /// What is not a value goes away when somebody leaves the field.
  void _onFocus(bool isInside) {
    setState(() => _isInside = isInside);
    if (isInside || !isAppInFront) return;
    if (_isEnabled && !_isTold) _takeTyped();
    _write('');
  }

  /// A tap beside the text puts the cursor there, too.
  void _onTap() {
    final input = focusNode.context
        ?.findAncestorStateOfType<EditableTextState>();
    input?.requestKeyboard();
    _list?.open();
  }

  // What somebody sees.

  Style _tagLook(BuildContext context, Set<WidgetState> states) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: plainTag(base).merge(
        Style(
          // A line of them is as high as one of text.
          minHeight: 24,
          padding: const EdgeInsetsDirectional.fromSTEB(8, 2, 5, 2),
          textStyle: const TextStyle(fontSize: 13),
          focused: base.focusLine(),
        ),
      ),
      part: (theme) => theme.tag,
      own: widget.tagStyle,
      states: states.difference({WidgetState.disabled}),
    );
  }

  Widget _buildTag(BuildContext context, Object value, RawTagDetails tag) =>
      ChipBox(
        label: _textOf(value),
        isFocused: tag.focused,
        onDeleted: _isEnabled && _canChange(value as T) ? tag.onDeleted : null,
        look: _tagLook,
        crossScale: 0.8,
        crossStyle: widget.buttonStyle,
      );

  Widget _buildRow(BuildContext context, Object row, Set<WidgetState> states) {
    final value = row is _OptionOf<T> ? row.value : null;
    final isMarked = value != null && isChosen(value);
    return Semantics(
      selected: isMarked ? true : null,
      child: OptionRow(
        states: {...states, if (isMarked) WidgetState.selected},
        leading: value == null ? const StyledGlyph(RawGlyph.add) : null,
        isMarked: isMarked,
        style: widget.itemStyle,
        child: value == null
            ? Text(_textOf(row))
            : widget.itemBuilder?.call(context, value) ?? Text(_textOf(row)),
      ),
    );
  }

  Widget _buildInput(
    BuildContext context,
    FloatingListState list,
    RawComboboxField field,
    Style look,
    Set<WidgetState> states,
  ) => ListField(
    list: list,
    controller: controller,
    focusNode: focusNode,
    isOpen: field.isOpen,
    canOpen: _isEnabled && _hasOptions,
    child: Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onKeyEvent: (_, event) => _onKey(field, event),
      child: FieldInput(
        look: look,
        states: states,
        statesController: statesController,
        controller: controller,
        focusNode: focusNode,
        hintText: widget.values.isEmpty ? widget.hintText : null,
        hintStyle: widget.hintStyle,
        enabled: _isEnabled,
        autofocus: widget.autofocus,
        // A name isn't in the dictionary of a phone.
        autocorrect: false,
        onChanged: _onTyped,
        onTap: list.open,
        onEditingComplete: () {
          // In a browser, this also comes for a key that has done that already.
          final keys = HardwareKeyboard.instance.logicalKeysPressed;
          if (!keys.any(enterKeys.contains)) _submit(field, isKey: false);
        },
        builder: (input) {
          final Size(:width, :height) = RawTapTargets.of(context).sizeOn();
          return _AsWideAsText(
            child: RawTapTargetPadding(
              // With less space beside the last tag, it needs another line.
              minSize: Size(max(32, width), height),
              child: input,
            ),
          );
        },
      ),
    ),
  );

  /// Whether there is something to see before somebody types.
  bool get _hasOptions =>
      widget.options.isNotEmpty ||
      widget.search == null && widget.onCreate == null;

  Widget _buildBox(
    BuildContext context,
    FloatingListState list,
    List<Widget> tags,
    Widget input,
    Style look,
    Set<WidgetState> states,
  ) => TextFieldTapRegion(
    child: MouseRegion(
      cursor: _isEnabled ? SystemMouseCursors.text : MouseCursor.defer,
      onEnter: (_) => setState(() => _isOver = true),
      onExit: (_) => setState(() => _isOver = false),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        excludeFromSemantics: true,
        onTap: _isEnabled ? _onTap : null,
        child: ValueListenableBuilder(
          valueListenable: list.isShown,
          builder: (context, isOpen, child) => FieldBox(
            look: look.merge(_spaceBeforeTags(context, look)),
            states: states,
            leading: widget.leading,
            trailing: ListButtons(
              hasCross: false,
              onToggle: _isEnabled ? () => list.toggle(focusNode) : null,
              isOpen: isOpen,
              canOpen: _hasOptions,
              isSearching: isSearching,
              style: widget.buttonStyle,
            ),
            child: child!,
          ),
          child: Gliding(
            places: const [],
            padding: paddingOf(context, look),
            motion: look.motion,
            builder: (context, box) => InLines(
              spacing: 6,
              around: box,
              fillsLine: true,
              passesFocusOn: false,
              children: [
                for (final tag in tags) _readable(tag),
                KeyedSubtree(key: const PartKey(_AsWideAsText), child: input),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  /// A tag that nobody can remove is only a text for a screen reader.
  Widget _readable(Widget tag) {
    final value = (tag.key! as ValueKey<Object>).value as T;
    final canRemove = _isEnabled && _canChange(value);
    return Semantics(
      key: tag.key,
      container: !canRemove,
      label: canRemove ? null : _nameOf(value),
      child: ExcludeSemantics(excluding: !canRemove, child: tag),
    );
  }

  /// A tag is a box in a box, so it is as far from the start as from the top.
  Style? _spaceBeforeTags(BuildContext context, Style look) {
    if (widget.values.isEmpty || widget.leading != null) return null;
    final padding = paddingOf(context, look);
    final isMirrored = Directionality.of(context) == TextDirection.rtl;
    final start = isMirrored ? padding.right : padding.left;
    final space = min(start, padding.top);
    return Style(
      padding: isMirrored
          ? padding.copyWith(right: space)
          : padding.copyWith(left: space),
    );
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.onCreate != null ||
          widget.values.every((value) => nameOf(value) != null),
      'Some values of this StyledMultiSelect are not in its options: '
      '${widget.values.where((value) => nameOf(value) == null).join(', ')}. '
      'With a search, the options have to say what they are called.',
    );
    final base = BaseLook.of(context);
    final isWrong =
        widget.errorText != null || RawInputDecorator.isErrorOf(context);
    final states = {
      ...statesOf(isEnabled: _isEnabled, isWrong: isWrong),
      if (_isEnabled && _isInside) WidgetState.focused,
      if (_isEnabled && _isOver) WidgetState.hovered,
    };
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
      child: ListStatus(
        isSearching: isSearching,
        child: StyledField(
          labelText: widget.labelText,
          helperText: widget.helperText,
          errorText: widget.errorText,
          required: widget.required,
          enabled: _isEnabled,
          focusNode: focusNode,
          labelStyle: widget.labelStyle,
          helperStyle: widget.helperStyle,
          semanticLabel: widget.semanticLabel,
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            descendantsAreFocusable: _isEnabled,
            onFocusChange: _onFocus,
            child: FloatingList(
              key: _listKey,
              look: (context, side) =>
                  optionsLook(context, side: side, own: widget.menuStyle),
              onClosed: stopSearching,
              builder: (context, list) => RawTagInput<Object>(
                values: [...widget.values],
                onChanged: _onChanged,
                options: search == null ? _rows : const [],
                search: search == null ? null : _searchRows,
                isOptionEnabled: _canChoose,
                displayStringForOption: _textOf,
                separators: const [],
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
                surfaceBuilder: (context, options) => list.buildSurface(
                  context,
                  _shown.firstOrNull is _NoOption
                      ? Semantics(
                          container: true,
                          liveRegion: true,
                          child: OptionsNote(
                            noteIn(context),
                            itemStyle: widget.itemStyle,
                            style: widget.hintStyle,
                          ),
                        )
                      : options,
                ),
                optionBuilder: _buildRow,
                errorBuilder: search == null
                    ? null
                    : (context, error) => OptionsError(
                        error,
                        itemStyle: widget.itemStyle,
                        noteStyle: widget.helperStyle,
                      ),
                tagBuilder: _buildTag,
                fieldBuilder: (context, field) =>
                    _buildInput(context, list, field, look, states),
                layoutBuilder: (context, tags, input) =>
                    _buildBox(context, list, tags, input, look, states),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Everything that is in the list of a [StyledMultiSelect] without a search.
/// ui_core keeps this, so it always has the options of the field.
class _Rows<T extends Object> extends IterableBase<_Row> {
  _Rows(this._field);

  final _StyledMultiSelectState<T> _field;

  Map<T, String>? _before;
  List<_OptionOf<T>> _all = const [];

  List<_OptionOf<T>> get all {
    final now = _field.widget.options;
    if (!identical(now, _before) || now.length != _all.length) {
      _before = now;
      _all = [for (final option in now.keys) _OptionOf(option)];
    }
    return _all;
  }

  @override
  Iterator<_Row> get iterator => all.iterator;

  @override
  Iterable<_Row> where(bool Function(_Row row) test) =>
      _FittingRows<T>(this, _field.controller.text.trim(), test);
}

/// Those of them that fit a [text], and maybe something else.
///
/// ui_core goes through all of them each time that it builds its list. With
/// thousands of options, that would take too long. So this only looks for them
/// again if there are others.
class _FittingRows<T extends Object> extends IterableBase<_Row> {
  _FittingRows(this._rows, this.text, this._test);

  final _Rows<T> _rows;
  final String text;
  final bool Function(_Row row) _test;

  List<_Row>? _before;
  List<_Row> _found = const [];

  List<_Row> get _all {
    final now = _rows.all;
    if (!identical(now, _before)) {
      _before = now;
      _found = _rows._field._rowsFor(now.where(_test).toList(), text);
    }
    return _rows._field._shown = _found;
  }

  /// ui_core leaves out what is chosen, but here that has a check mark.
  @override
  Iterable<_Row> where(bool Function(_Row row) test) => this;

  @override
  Iterator<_Row> get iterator => _all.iterator;

  @override
  int get length => _all.length;

  @override
  _Row elementAt(int index) => _all[index];
}

/// Is only as wide as the text that somebody types, if it can be. A text field
/// would take all of the space.
class _AsWideAsText extends SingleChildRenderObjectWidget {
  const _AsWideAsText({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAsWideAsText();
}

class _RenderAsWideAsText extends RenderProxyBox {
  BoxConstraints _limitsIn(BoxConstraints limits) =>
      limits.tighten(width: child!.getMaxIntrinsicWidth(double.infinity));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      child!.getDryLayout(_limitsIn(constraints));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child!.getDryBaseline(_limitsIn(constraints), baseline);

  @override
  void performLayout() {
    child!.layout(_limitsIn(constraints), parentUsesSize: true);
    size = child!.size;
  }
}
