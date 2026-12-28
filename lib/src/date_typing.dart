import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/part_key.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// The builders for the parts of a date or of a time, for a field of ui_core.
typedef PartBuilders = ({
  RawDateSegmentBuilder segment,
  RawDateLiteralBuilder literal,
  RawDateFieldFrameBuilder frame,
});

/// Lets somebody type `06/20/2026 6:30 PM` or two dates at once.
///
/// In ui_core, typing goes on from one part of a day to the next one by itself.
/// Here, it also goes on from the end of the day to what is after it.
class DateTyping {
  /// Creates this for all parts below a [field].
  DateTyping(this.field);

  /// The focus of the whole field.
  final FocusNode Function() field;

  /// What somebody can type between two parts.
  static const _separators = '/.-:, ';

  static final _modifiers = {
    LogicalKeyboardKey.shift,
    LogicalKeyboardKey.shiftLeft,
    LogicalKeyboardKey.shiftRight,
    LogicalKeyboardKey.altGraph,
  };

  /// Where somebody has typed the last character.
  FocusNode? _typedAt;

  /// Starts to listen to the keys. Somebody has to call [stop] later.
  void start() => FocusManager.instance.addEarlyKeyEventHandler(_onKey);

  /// Doesn't listen to the keys any more.
  void stop() {
    _typedAt = null;
    FocusManager.instance.removeEarlyKeyEventHandler(_onKey);
  }

  KeyEventResult _onKey(KeyEvent event) {
    final part = FocusManager.instance.primaryFocus;
    if (event is KeyUpEvent ||
        part == null ||
        // On some keyboards, a slash or a colon needs two keys.
        _modifiers.contains(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    final typedAt = _typedAt;
    _typedAt = null;
    final HardwareKeyboard(:isShiftPressed, :isControlPressed, :isMetaPressed) =
        HardwareKeyboard.instance;
    final isTab = event.logicalKey == LogicalKeyboardKey.tab;
    if (!isTab) {
      final isShortcut = isControlPressed || isMetaPressed;
      final character = isShortcut ? null : event.character;
      if (character?.length != 1) return KeyEventResult.ignored;
      _typedAt = part;
      if (!_separators.contains(character!)) return KeyEventResult.ignored;
    }
    if (typedAt != null && typedAt != part) {
      // Somebody has typed this for the part before this one, and the next
      // space, too. Within a day or a time, ui_core knows that.
      if (!isTab) _typedAt = typedAt;
      return _afterDay(typedAt) == part && !(isTab && isShiftPressed)
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    final next = !isTab && isFilledIn(part) ? _afterDay(part) : null;
    if (next == null) return KeyEventResult.ignored;
    next.requestFocus();
    return KeyEventResult.handled;
  }

  /// Whether the [part] with this focus has a value.
  static bool isFilledIn(FocusNode part) =>
      !(_detailsOf(part)?.isPlaceholder ?? false);

  /// What is in the [part] with this focus.
  static RawDateSegmentDetails? _detailsOf(FocusNode part) {
    RawDateSegmentDetails? details;
    void visit(Element element) {
      if (element.widget case final WatchedPart part) {
        details = part.details;
      } else {
        element.visitChildElements(visit);
      }
    }

    part.context?.visitChildElements(visit);
    return details;
  }

  /// If this [part] is the last one of a day, this is the first one after that
  /// day, such as the hour.
  FocusNode? _afterDay(FocusNode part) {
    final parts = [...field().traversalDescendants];
    final index = parts.indexOf(part) + 1;
    if (index == 0 || index == parts.length) return null;
    RawDateField? dayOf(FocusNode part) =>
        part.context?.findAncestorWidgetOfExactType<RawDateField>();
    final day = dayOf(part), next = parts[index];
    return day == null || identical(day, dayOf(next)) ? null : next;
  }

  /// Goes on from the last part of a day. All others have done that already.
  void _goOn() {
    final part = FocusManager.instance.primaryFocus;
    if (part != null) _afterDay(part)?.requestFocus();
  }
}

/// A part of a date or of a time, which notices when somebody has typed all of
/// it. ui_core doesn't say that.
class WatchedPart extends StatefulWidget {
  /// Watches the [details] of a part.
  const WatchedPart({
    super.key,
    required this.details,
    required this.typing,
    required this.child,
  });

  /// What is in the part.
  final RawDateSegmentDetails details;

  /// What goes on then.
  final DateTyping typing;

  /// What it looks like.
  final Widget child;

  @override
  State<WatchedPart> createState() => _WatchedPartState();
}

class _WatchedPartState extends State<WatchedPart> {
  @override
  void didUpdateWidget(WatchedPart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isTyped(oldWidget.details, widget.details)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (_node?.hasPrimaryFocus ?? false)) widget.typing._goOn();
    });
  }

  FocusNode? get _node => Focus.maybeOf(context, scopeOk: true);

  /// Whether somebody has typed the last digit of a year, a month or a day.
  /// With an arrow key, a number only gets one larger or smaller.
  bool _isTyped(RawDateSegmentDetails before, RawDateSegmentDetails now) {
    bool isCurrent(RawDateSegmentDetails details) =>
        details.states.contains(WidgetState.focused);
    if (now.isPlaceholder || !isCurrent(before) || !isCurrent(now)) {
      return false;
    }
    final old = before.isPlaceholder ? '' : before.text;
    final isLonger =
        now.text.length == old.length + 1 && now.text.startsWith(old);
    if (now.type == RawDateSegmentType.year) {
      return isLonger && now.text.length == 4;
    }
    // No number of a month is higher than 12, and no one of a day than 31.
    final most = switch (now.type) {
      RawDateSegmentType.month => 1,
      RawDateSegmentType.day => 3,
      _ => null,
    };
    if (most == null) return false;
    final number = _numberOf(context, now.text);
    final oldNumber = _numberOf(context, old);
    return isLonger && old.isNotEmpty ||
        old.isNotEmpty && oldNumber == 0 ||
        number > most && number < 10 && (number - oldNumber).abs() != 1;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The number that these digits stand for, in the script of the language.
int _numberOf(BuildContext context, String digits) {
  final zero = _zeroOf(context);
  return digits.codeUnits.fold(0, (sum, unit) => sum * 10 + unit - zero);
}

int _zeroOf(BuildContext context) =>
    RawWidgetsLocalizations.of(context).formatDecimal(0).codeUnitAt(0);

/// A date that somebody types part by part, in the field of ui_core.
///
/// This knows what somebody means with a year of one or two digits, also while
/// they still write it. The app hears of it as soon as nothing else can follow.
///
/// On a phone, the field keeps the focus if somebody presses a button that
/// saves everything, so ui_core still waits for the rest of a number. The app
/// hears then what there is to see.
class TypedDate extends StatefulWidget {
  /// Creates a field for a [value], whose parts look like the [builders] say.
  const TypedDate({
    super.key,
    required this.value,
    required this.onChanged,
    required this.builders,
    required this.firstYear,
    required this.lastYear,
    this.semanticLabel,
    this.autofocus = false,
    this.onEditingComplete,
  });

  /// What the app says.
  final DateTime? value;

  /// Called with what somebody has typed, or with null while a part of it is
  /// missing. Without it, the field is disabled.
  final ValueChanged<DateTime?>? onChanged;

  /// What the parts look like.
  final PartBuilders builders;

  /// The first year that the app takes, and the last one. Somebody can type any
  /// other one, too.
  final int firstYear, lastYear;

  /// What a screen reader calls all parts together.
  final String? semanticLabel;

  /// Whether the first part has the focus at the start.
  final bool autofocus;

  /// Called with the enter key.
  final VoidCallback? onEditingComplete;

  @override
  State<TypedDate> createState() => _TypedDateState();
}

class _TypedDateState extends State<TypedDate> {
  /// What is in the parts.
  final _parts = <RawDateSegmentType, RawDateSegmentDetails>{};

  /// What the app has said, or heard, last.
  DateTime? _known;

  /// What ui_core has said, or got, last.
  DateTime? _said;

  /// What ui_core gets.
  DateTime? _given;

  /// How often the field has started again with what the app says.
  int _round = 0;

  /// The day that the app says.
  DateTime? get _value => switch (widget.value) {
    final date? => DateTime(date.year, date.month, date.day),
    null => null,
  };

  @override
  void initState() {
    super.initState();
    _known = _value;
    _give(_value);
  }

  @override
  void didUpdateWidget(TypedDate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value) return;
    if (_value != _known) {
      // If the app has heard of something unfinished, ui_core still waits for
      // the rest of it. It doesn't forget that because of another value.
      if (_known != _said) _round++;
      _known = _value;
      _give(_value);
    } else if (_said == _known) {
      // The app only repeats what it has heard. If somebody has typed something
      // else in the meantime, ui_core must not get that any more.
      _given = _value;
    }
  }

  void _give(DateTime? value) {
    _said = value;
    // It only takes a value that is new. It ignores the seconds, but it notices
    // that they are other ones.
    _given = value?.copyWith(second: _given?.second == 1 ? 2 : 1);
  }

  void _onChanged(DateTime? value) {
    _said = value;
    // For ui_core, a year of one digit is one from about 2000 years ago.
    final isShort = _parts[RawDateSegmentType.year]?.text.length == 1;
    final meant = value != null && isShort && value.year < 10
        ? _dateOf(_fullYear(value.year), value.month, value.day)
        : value;
    _tell(meant);
    // Now ui_core has to know it, too.
    if (meant != value) setState(() => _give(meant));
  }

  void _tell(DateTime? value) {
    if (value == _known) return;
    _known = value;
    widget.onChanged?.call(value);
  }

  int? _numberIn(RawDateSegmentType type) => switch (_parts[type]) {
    RawDateSegmentDetails(isPlaceholder: false, :final text) => _numberOf(
      context,
      text,
    ),
    _ => null,
  };

  /// The year that there is to see.
  int? get _year {
    final year = _numberIn(RawDateSegmentType.year);
    // The real year 27 also has two digits once somebody has typed 0027.
    return year == null || year > 99 || year == _said?.year
        ? year
        : _fullYear(year);
  }

  /// The date that there is to see, unless a part of it is missing.
  DateTime? get _shown => switch ((
    _year,
    _numberIn(RawDateSegmentType.month),
    _numberIn(RawDateSegmentType.day),
  )) {
    (final year?, final month? && > 0, final day? && > 0) => _dateOf(
      year,
      month,
      day,
    ),
    _ => null,
  };

  /// Whether there is only the start of a number to see, such as the 0 of a
  /// month or the 20 of 2027.
  bool get _isUnfinished {
    if (_numberIn(RawDateSegmentType.month) == 0 ||
        _numberIn(RawDateSegmentType.day) == 0) {
      return true;
    }
    final year = _parts[RawDateSegmentType.year];
    if (year == null ||
        year.isPlaceholder ||
        year.text.length == 4 ||
        !year.states.contains(WidgetState.focused)) {
      return false;
    }
    if (year.text.length != 2) return true;
    // No year that the app takes starts with 27, so this is all of it.
    final start = _numberOf(context, year.text);
    return start >= widget.firstYear ~/ 100 && start <= widget.lastYear ~/ 100;
  }

  /// This day, or the last one of the month if that is shorter.
  DateTime _dateOf(int year, int month, int day) =>
      DateTime(year, month, min(day, DateTime.utc(year, month + 1, 0).day));

  /// The first one of the 100 years that two digits can stand for.
  ///
  /// As usual, they start 80 years ago. But they start earlier or later if the
  /// app takes more of them then, such as for a day when somebody was born.
  int get _start {
    final TypedDate(:firstYear, :lastYear) = widget;
    final usual = DateTime.now().year - _yearsBefore;
    final latest = lastYear - 99;
    return firstYear < usual
        ? max(firstYear, min(usual, latest))
        : min(firstYear, max(usual, latest));
  }

  /// How many of these years are before today for ui_core.
  static const _yearsBefore = 80;

  /// The year that somebody means with one or two digits.
  int _fullYear(int digits) => _start + (digits - _start) % 100;

  @override
  Widget build(BuildContext context) {
    final TypedDate(:builders, :onChanged) = widget;
    return TapRegion(
      onTapOutside: (_) => _tell(_shown),
      child: RawDateField(
        key: PartKey(_round),
        value: _given,
        // It counts from there what two digits mean. The first and the last day
        // would do more: the arrow keys would start at the first one.
        currentDate: DateTime(_start + _yearsBefore),
        onChanged: onChanged == null ? null : _onChanged,
        segmentBuilder: (context, details) {
          _parts[details.type] = details;
          return builders.segment(context, details);
        },
        literalBuilder: builders.literal,
        frameBuilder: (context, states, parts) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_isUnfinished) _tell(_shown);
          });
          return builders.frame(context, states, parts);
        },
        semanticLabel: widget.semanticLabel,
        autofocus: widget.autofocus && _round == 0,
        onEditingComplete: widget.onEditingComplete,
      ),
    );
  }
}
