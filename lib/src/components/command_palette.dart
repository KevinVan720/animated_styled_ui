import 'dart:async';
import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/beside.dart';
import 'package:animated_styled_ui/src/components/dialog.dart';
import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/components/kbd.dart';
import 'package:animated_styled_ui/src/components/menu_button.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/in_front.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/moving_list.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/text_menu.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Something that somebody can do in an app, for a command palette.
@immutable
class StyledCommand with Diagnosticable {
  /// Creates a command.
  const StyledCommand({
    required this.label,
    required this.onPressed,
    this.icon,
    this.detail,
    this.shortcut,
    this.group,
    this.keywords = const [],
  });

  /// Its text.
  final String label;

  /// Called after the palette has closed. Without it, the command is disabled.
  final VoidCallback? onPressed;

  /// What is before the text.
  final Widget? icon;

  /// What helps to tell it from others, such as the project of a task. It is at
  /// the end, in a paler color.
  final String? detail;

  /// The keys that do the same. This only shows them: the app has to listen to
  /// them, for example with a [CallbackShortcuts].
  final MenuSerializableShortcut? shortcut;

  /// The title above it, and above all others with the same one.
  final String? group;

  /// Other words that find it. The [label], the [detail] and the [group] do
  /// that already.
  final List<String> keywords;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(StringProperty('detail', detail, defaultValue: null))
      ..add(StringProperty('group', group, defaultValue: null))
      ..add(
        FlagProperty('enabled', value: onPressed != null, ifFalse: 'disabled'),
      );
  }
}

/// Opens a command palette: a field that finds one of many [commands] while
/// somebody types.
///
/// ```dart
/// showStyledCommandPalette(
///   context: context,
///   hintText: 'What do you want to do?',
///   commands: [
///     StyledCommand(
///       label: 'New note',
///       icon: const Icon(Icons.add),
///       shortcut: const SingleActivator(LogicalKeyboardKey.keyN, meta: true),
///       onPressed: create,
///     ),
///     StyledCommand(label: 'Settings', onPressed: openSettings),
///   ],
/// );
/// ```
///
/// The arrow keys go through what it finds, the enter key does it, and the
/// escape key closes the palette. The first one is what fits best.
///
/// The [style] goes on top of [StyledThemeData.commandPalette]. For all other
/// parameters, see [StyledCommandPalette]. To open it with a shortcut, use a
/// [StyledCommandShortcut].
Future<void> showStyledCommandPalette({
  required BuildContext context,
  required List<StyledCommand> commands,
  String? hintText,
  String? emptyText,
  Style? style,
  Style? fieldStyle,
  Style? groupStyle,
  Style? itemStyle,
  String? semanticLabel,
  Color barrierColor = const Color(0x66000000),
}) async {
  final command = await openDialog<StyledCommand>(
    context: context,
    lookOf: (context) => _lookOf(context, style),
    semanticLabel:
        semanticLabel ??
        RawWidgetsLocalizations.of(context).commandPaletteLabel,
    isScrollable: false,
    barrierDismissible: true,
    barrierColor: barrierColor,
    builder: (context) => StyledCommandPalette(
      commands: commands,
      hintText: hintText,
      emptyText: emptyText,
      autofocus: true,
      onSelected: (command) {
        // Somebody could press a key while it closes.
        if (ModalRoute.of(context)!.isCurrent) Navigator.pop(context, command);
      },
      fieldStyle: fieldStyle,
      groupStyle: groupStyle,
      itemStyle: itemStyle,
      // That is the name of the route already.
      semanticLabel: '',
    ),
  );
  command?.onPressed?.call();
}

Style _lookOf(BuildContext context, Style? own) {
  final base = BaseLook.of(context);
  // The keyboard of a phone can take a lot of the space.
  final space =
      MediaQuery.sizeOf(context).height -
      MediaQuery.viewInsetsOf(context).bottom;
  return lookOf(
    context,
    base: base,
    plain: plainSurface(base).merge(
      Style(
        width: double.infinity,
        maxWidth: 560,
        maxHeight: 440,
        margin: EdgeInsets.fromLTRB(16, min(120, space * 0.15), 16, 16),
        padding: const EdgeInsets.all(4),
        // The field stays where it is if there is less below it.
        selfAlignment: Alignment.topCenter,
        shape: base.corners(1.25),
        hidden: const Style(opacity: 0, scale: 0.97, offset: Offset(0, -8)),
      ),
    ),
    kind: (theme) => theme.popups,
    part: (theme) => theme.commandPalette,
    own: own,
  );
}

/// What is in a command palette, for a page, a sheet or a dialog of your own.
///
/// ```dart
/// showStyledBottomSheet(
///   context: context,
///   isScrollable: false,
///   builder: (context) => StyledCommandPalette(
///     commands: commands,
///     onSelected: (command) {
///       Navigator.pop(context);
///       command.onPressed!();
///     },
///   ),
/// )
/// ```
///
/// It has no box around it. If there is too little space, the commands scroll
/// below the field. To open it in front of the page, use
/// [showStyledCommandPalette].
class StyledCommandPalette extends StatefulWidget {
  /// Creates a field that finds commands.
  const StyledCommandPalette({
    super.key,
    required this.commands,
    this.hintText,
    this.emptyText,
    this.autofocus = false,
    this.onSelected,
    this.fieldStyle,
    this.groupStyle,
    this.itemStyle,
    this.semanticLabel,
  });

  /// What there is to find. While the field is empty, these are all there, in
  /// their order.
  final List<StyledCommand> commands;

  /// What is in the field while it is empty. Without this, it is "Search" in
  /// the language of the app.
  final String? hintText;

  /// What is below the field if it finds nothing. Without this, it is "No
  /// results" in the language of the app.
  final String? emptyText;

  /// Whether the field has the focus at the start.
  final bool autofocus;

  /// Called for a command that somebody has chosen, in place of its
  /// [StyledCommand.onPressed].
  final ValueChanged<StyledCommand>? onSelected;

  /// What the field looks like, on top of [StyledThemeData.commandField].
  final Style? fieldStyle;

  /// What the title of each group looks like, on top of
  /// [StyledThemeData.commandGroup].
  final Style? groupStyle;

  /// What each command looks like, on top of [StyledThemeData.menuItem]. The
  /// one that the enter key does is in the state [WidgetState.focused].
  final Style? itemStyle;

  /// What a screen reader calls the commands. Without this, it is "Commands" in
  /// the language of the app.
  final String? semanticLabel;

  @override
  State<StyledCommandPalette> createState() => _StyledCommandPaletteState();
}

/// A command, and the row that shows it.
typedef _Row = ({StyledCommand command, GlobalKey key});

class _StyledCommandPaletteState extends State<StyledCommandPalette> {
  /// What somebody types, and what ui_core looks for. These are only different
  /// for a moment in [_startAgain].
  final _text = TextEditingController();
  final _search = TextEditingController();

  /// The command that the enter key does.
  GlobalKey? _active;

  final _list = GlobalKey<MovingListState>();
  final _empty = GlobalKey();

  /// The rows of all groups and commands, by what is in them. An app can create
  /// the same commands again and again. If there are several with the same text,
  /// they also have a number.
  var _rows = <(String? group, String? label, int number), GlobalKey>{};
  late List<RawCommand> _commands;

  String _query = '';

  @override
  void initState() {
    super.initState();
    _commands = _toRaw();
    _text.addListener(_onText);
  }

  @override
  void didUpdateWidget(StyledCommandPalette oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = _rows.keys.toList();
    _commands = _toRaw();
    if (!listEquals(before, _rows.keys.toList())) {
      _list.currentState?.remember();
    }
    _checkActive();
  }

  @override
  void dispose() {
    _text.dispose();
    _search.dispose();
    super.dispose();
  }

  /// If there are other commands now, the enter key could do another one than
  /// before, or none at all: ui_core only knows the number of the active one.
  void _checkActive() {
    final before = _active;
    // If somebody has scrolled it away, nobody can know.
    if (before != null && before.currentContext == null) return;
    _active = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final now = _active;
      if (mounted && (now == null || before != null && now != before)) {
        _startAgain();
      }
    });
  }

  /// Makes the first command the active one, as a new text does.
  void _startAgain() {
    _list.currentState?.remember(toTop: true);
    _search
      ..text = '$_query '
      ..text = _query;
  }

  void _onText() {
    if (_text.text == _query) return;
    _query = _text.text;
    _list.currentState?.remember(toTop: true);
    _search.text = _query;
  }

  List<RawCommand> _toRaw() {
    final before = _rows;
    _rows = {};
    GlobalKey add(String? group, String? label, int number) =>
        _rows[(group, label, number)] =
            before[(group, label, number)] ?? GlobalKey();

    final raw = <RawCommand>[];
    for (final command in widget.commands) {
      final StyledCommand(:group, :label, :detail, :keywords) = command;
      if (!_rows.containsKey((group, null, 0))) add(group, null, 0);
      var number = 0;
      while (_rows.containsKey((group, label, number))) {
        number++;
      }
      raw.add(
        RawCommand(
          label: label,
          group: group,
          keywords: [...keywords, ?detail, ?group],
          enabled: command.onPressed != null,
          data: (command: command, key: add(group, label, number)),
        ),
      );
    }
    return raw;
  }

  void _run(RawCommand raw) {
    final command = (raw.data! as _Row).command;
    switch (widget.onSelected) {
      case final onSelected?:
        onSelected(command);
      case null:
        command.onPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) => LimitedBox(
    maxWidth: Place.fieldWidth,
    child: OwnPlaces(
      child: RawCommandPalette(
        commands: _commands,
        controller: _search,
        autofocus: widget.autofocus,
        maxHeight: double.infinity,
        semanticLabel: widget.semanticLabel,
        onSelected: _run,
        fieldBuilder: (context, field) => _Field(
          field,
          controller: _text,
          hintText: widget.hintText,
          style: widget.fieldStyle,
        ),
        groupBuilder: (context, group) => MovingListRow(
          key: _rows[(group, null, 0)]!,
          child: _GroupTitle(group, style: widget.groupStyle),
        ),
        itemBuilder: (context, raw, states) {
          final (:command, :key) = raw.data! as _Row;
          if (raw.enabled && states.contains(WidgetState.focused)) {
            _active = key;
          }
          return MovingListRow(
            key: key,
            child: _CommandRow(
              command,
              style: widget.itemStyle,
              states: states,
            ),
          );
        },
        emptyBuilder: (context) =>
            MovingListRow(key: _empty, child: _Nothing(widget.emptyText)),
        layoutBuilder: (context, field, results) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            field,
            const MenuLine(),
            Flexible(
              child: MovingList(
                key: _list,
                aboutSize: Size(Place.fieldWidth, 40.0 * _rows.length),
                motion: BaseLook.of(context).motion,
                // A click on a command doesn't take the focus from the field.
                child: TextFieldTapRegion(child: results),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The field at the top. It has no box, because it always has the focus.
class _Field extends StatefulWidget {
  const _Field(
    this.field, {
    required this.controller,
    required this.hintText,
    required this.style,
  });

  final RawComboboxField field;
  final TextEditingController controller;
  final String? hintText;
  final Style? style;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  /// With an input method, the enter key can also end a word. Then it has to
  /// get there, and ui_core would do a command.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) =>
      enterKeys.contains(event.logicalKey) &&
          !widget.controller.value.composing.isCollapsed
      ? KeyEventResult.skipRemainingHandlers
      : KeyEventResult.ignored;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onKeyEvent: _onKey,
    child: ValueListenableBuilder(
      valueListenable: _states,
      builder: (context, states, _) => _build(context, {...states}),
    ),
  );

  Widget _build(BuildContext context, Set<WidgetState> states) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        minHeight: max(44, base.target),
        padding: const EdgeInsets.all(8),
        shape: base.corners(0.75),
        textStyle: TextStyle(color: base.ink, fontSize: 16),
        motion: base.motion,
      ),
      part: (theme) => theme.commandField,
      own: widget.style,
      states: states,
    );
    final inside = base.inside(look);
    final hint =
        widget.hintText ?? RawWidgetsLocalizations.of(context).searchFieldLabel;
    final RawComboboxField(:focusNode, :submit) = widget.field;
    return Place(
      look: look,
      child: MovingBox(
        states: states,
        style: Style(textStyle: look.textStyle, motion: look.motion),
        child: RawTextField(
          controller: widget.controller,
          focusNode: focusNode,
          statesController: _states,
          hintText: hint,
          textInputAction: TextInputAction.go,
          autocorrect: false,
          onEditingComplete: submit,
          contextMenuBuilder: TextMenu.on(context),
          cursorColor: inside.accentLine,
          selectionColor: inside.accentLine.withValues(alpha: 0.3),
          builder: (context, field) => FieldBox(
            look: look,
            states: states,
            leading: StyledGlyph(RawGlyph.search, color: inside.tint(0.62)),
            child: RawTextFieldHint(
              field: field,
              hint: Part(
                look: lookOf(
                  context,
                  base: inside,
                  plain: plainHint(inside),
                  part: (theme) => theme.fieldHint,
                ),
                child: Text(hint),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title, {required this.style});

  final String title;
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    return Part(
      look: lookOf(
        context,
        base: base,
        plain: Style(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
          textStyle: TextStyle(color: base.paleText, fontSize: 12),
          motion: base.motion,
        ),
        part: (theme) => theme.commandGroup,
        own: style,
      ),
      // ui_core says that it is a title, but not its level.
      child: Semantics(headingLevel: usualHeadingLevel, child: Text(title)),
    );
  }
}

class _CommandRow extends StatelessWidget {
  const _CommandRow(this.command, {required this.style, required this.states});

  final StyledCommand command;
  final Style? style;
  final Set<WidgetState> states;

  @override
  Widget build(BuildContext context) {
    final StyledCommand(:label, :icon, :detail, :shortcut) = command;
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: plainItem(base),
      part: (theme) => theme.menuItem,
      own: style,
      states: states,
      answersTo: answersToAll,
    );
    return Part(
      look: look,
      states: states,
      child: ItemRow(
        leading: icon,
        trailing: shortcut == null ? null : StyledKbd.shortcut(shortcut),
        child: detail == null
            ? Text(label)
            : Beside(
                isAtEnd: false,
                texts: Text(label),
                button: Text(
                  detail,
                  style: TextStyle(color: base.inside(look).paleText),
                ),
              ),
      ),
    );
  }
}

/// What is there if nothing is found.
class _Nothing extends StatelessWidget {
  const _Nothing(this.text);

  final String? text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
    child: Text(
      text ?? RawWidgetsLocalizations.of(context).noResultsLabel,
      style: TextStyle(color: BaseLook.of(context).paleText),
    ),
  );
}

/// Opens a command palette with Ctrl and K, or with Cmd and K on a Mac.
///
/// ```dart
/// StyledCommandShortcut(
///   onOpen: () => showStyledCommandPalette(
///     context: context,
///     commands: commands,
///   ),
///   child: const HomePage(),
/// )
/// ```
///
/// This can be around a whole app or around one of its pages, and it doesn't
/// matter where the focus is. Around a page, it does nothing while something
/// is in front of that, such as a dialog.
///
/// A phone has no such keys, so there should also be a button that does the
/// same.
class StyledCommandShortcut extends StatefulWidget {
  /// Listens to a shortcut.
  const StyledCommandShortcut({
    super.key,
    this.shortcuts = const [
      SingleActivator(LogicalKeyboardKey.keyK, control: true),
      SingleActivator(LogicalKeyboardKey.keyK, meta: true),
    ],
    required this.onOpen,
    required this.child,
  });

  /// The shortcuts. Each of them opens the palette.
  final List<ShortcutActivator> shortcuts;

  /// Opens the palette. If this returns a future, the shortcut does nothing
  /// until that completes. So nothing opens twice.
  final FutureOr<void> Function() onOpen;

  /// The app, or a page of it.
  final Widget child;

  @override
  State<StyledCommandShortcut> createState() => _StyledCommandShortcutState();
}

class _StyledCommandShortcutState extends State<StyledCommandShortcut> {
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    // At the start, no widget in a page has the focus. So a [Focus] around the
    // page would hear nothing.
    FocusManager.instance.addLateKeyEventHandler(_onKey);
  }

  @override
  void dispose() {
    FocusManager.instance.removeLateKeyEventHandler(_onKey);
    super.dispose();
  }

  KeyEventResult _onKey(KeyEvent event) {
    final keys = HardwareKeyboard.instance;
    if (_isOpen ||
        !widget.shortcuts.any((shortcut) => shortcut.accepts(event, keys)) ||
        !isInFront(context)) {
      return KeyEventResult.ignored;
    }
    unawaited(_open());
    return KeyEventResult.handled;
  }

  Future<void> _open() async {
    _isOpen = true;
    try {
      await widget.onOpen();
    } finally {
      _isOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
