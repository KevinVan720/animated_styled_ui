import 'dart:async' show scheduleMicrotask;
import 'dart:math' show min;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// The builders for the parts of a date or of a time, for a field of ui_core.
typedef PartBuilders = ({
  RawDateSegmentBuilder segment,
  RawDateLiteralBuilder literal,
  RawDateFieldFrameBuilder frame,
});

/// Lets somebody type `06/20/2026 6:30 PM` at once, also over another date.
///
/// In ui_core, a part goes on to the next one by itself after its last digit.
/// If somebody then types a slash or presses tab, that goes on from there again.
/// So without this, the day keeps its old number. And the last part of a day
/// doesn't go on to the time.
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
    final hasGoneOn = typedAt != null && typedAt != part;
    _typedAt = null;
    final HardwareKeyboard(
      :isShiftPressed,
      :isControlPressed,
      :isMetaPressed,
      :isAltPressed,
    ) = HardwareKeyboard.instance;
    final isShortcut = isControlPressed || isMetaPressed;
    final character = isShortcut ? '' : event.character ?? '';
    final isCounted = part.context
        ?.findAncestorStateOfType<_TypedDateState>()
        ?._count(part, isAltPressed ? '' : character, isNext: typedAt == part);
    if (isCounted ?? false) {
      _typedAt = part;
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.tab) {
      return hasGoneOn && !isShiftPressed
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    if (character.length != 1) return KeyEventResult.ignored;
    _typedAt = part;
    if (!_separators.contains(character)) return KeyEventResult.ignored;
    if (hasGoneOn) {
      // This belongs to the part before this one, and so does the next space.
      _typedAt = typedAt;
      return KeyEventResult.handled;
    }
    final next = isFilledIn(part) ? _afterDay(part) : null;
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
    final number = _numberIn(context, now.text);
    final oldNumber = _numberIn(context, old);
    return isLonger && old.isNotEmpty ||
        old.isNotEmpty && oldNumber == 0 ||
        number > most && number < 10 && (number - oldNumber).abs() != 1;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The number that these digits stand for, in the script of the language.
int _numberIn(BuildContext context, String digits) {
  final zero = _zeroOf(context);
  return digits.codeUnits.fold(0, (sum, unit) => sum * 10 + unit - zero);
}

int _zeroOf(BuildContext context) =>
    RawWidgetsLocalizations.of(context).formatDecimal(0).codeUnitAt(0);

/// A date or a time that somebody types part by part, in a field of ui_core.
///
/// ui_core says after every digit which date there is now. With the 0 of `05`
/// for May, that is a day in the December before, which nobody has typed. So
/// this waits for the next digit then.
abstract class TypedParts<V extends Object> extends StatefulWidget {
  /// Creates a field for a [value], whose parts look like the [builders] say.
  const TypedParts({
    super.key,
    required this.value,
    required this.onChanged,
    required this.builders,
    this.semanticLabel,
    this.autofocus = false,
    this.onEditingComplete,
  });

  /// What the app says.
  final V? value;

  /// Called with what somebody has typed, or with null while a part of it is
  /// missing. Without it, the field is disabled.
  final ValueChanged<V?>? onChanged;

  /// What the parts look like.
  final PartBuilders builders;

  /// What a screen reader calls all parts together.
  final String? semanticLabel;

  /// Whether the first part has the focus at the start.
  final bool autofocus;

  /// Called with the enter key.
  final VoidCallback? onEditingComplete;
}

abstract class _TypedPartsState<W extends TypedParts<V>, V extends Object>
    extends State<W> {
  /// What is in the parts, in their order, and what was in them before that.
  Map<RawDateSegmentType, RawDateSegmentDetails> _parts = {}, _before = {};

  /// Those that ui_core has built so far.
  final _built = <RawDateSegmentType, RawDateSegmentDetails>{};

  /// Where they are.
  final _places = <RawDateSegmentType, BuildContext>{};

  /// What ui_core has said, or got, last.
  V? _said;

  /// What the app has said, or heard, last.
  V? _known;

  /// What ui_core gets. It only takes it if it is something else than before.
  V? _given;

  /// What the app says, as far as somebody can type it.
  V? get _value => widget.value;

  /// The part that has the focus.
  RawDateSegmentType? get _current => _currentIn(_parts);

  static RawDateSegmentType? _currentIn(
    Map<RawDateSegmentType, RawDateSegmentDetails> parts,
  ) => parts.values
      .where((part) => part.states.contains(WidgetState.focused))
      .firstOrNull
      ?.type;

  /// The number in a [part], if there is one.
  int? _numberOf(
    RawDateSegmentType part, [
    Map<RawDateSegmentType, RawDateSegmentDetails>? parts,
  ]) => switch ((parts ?? _parts)[part]) {
    RawDateSegmentDetails(isPlaceholder: false, :final text) => _numberIn(
      context,
      text,
    ),
    _ => null,
  };

  /// Whether the part with the focus only has the start of a number.
  bool get _isHalfTyped;

  /// What somebody means, if ui_core says this.
  V? _meant(V? said) => said;

  /// What somebody means with a part that they haven't finished. If it only has
  /// a 0, nobody can know that.
  V? get _unfinished => null;

  /// Whether nothing else can follow in such a part, although ui_core waits.
  bool get _isClear => false;

  /// What there is to see in a part.
  RawDateSegmentDetails _shown(RawDateSegmentDetails details) => details;

  /// Looks at the parts, which are all new.
  void _onParts() {}

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(W oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value) return;
    if (_value != _known) return _start();
    // The app only repeats what it has heard. If somebody has typed something
    // else in the meantime, ui_core must not get that any more.
    if (_said == _known) _given = _value;
  }

  /// Starts with what the app says, and forgets what somebody has typed.
  @mustCallSuper
  void _start() {
    _said = _known = _value;
    _give(_value);
  }

  void _give(V? value) => _given = value;

  void _onChanged(V? value) {
    _said = value;
    // Only the new parts tell whether this is right. But if the focus goes
    // away, everything is complete, and the field looks at once at what the app
    // says.
    final focus = FocusManager.instance.primaryFocus?.context;
    if (_current != null &&
        focus?.findAncestorStateOfType<_TypedPartsState>() != this) {
      _tell(_meant(_said));
    }
  }

  void _tell(V? value) {
    if (value == _known) return;
    _known = value;
    widget.onChanged?.call(value);
  }

  void _afterBuild() {
    if (!_isHalfTyped) return _tell(_meant(_said));
    if (_isClear) _tell(_unfinished);
  }

  /// Somebody presses something else, such as a button that saves it all. On a
  /// phone, the focus stays here then. But the app needs to know what there is
  /// to see.
  void _onTapOutside(PointerDownEvent event) {
    if (_isHalfTyped) _tell(_unfinished);
  }

  /// Builds the field of ui_core.
  Widget _buildField(BuildContext context);

  @override
  Widget build(BuildContext context) =>
      TapRegion(onTapOutside: _onTapOutside, child: _buildField(context));

  void _focus(RawDateSegmentType? part) {
    final place = _places[part];
    if (place == null || !place.mounted) return;
    Focus.maybeOf(place, createDependency: false)?.requestFocus();
  }

  /// The builders for ui_core.
  late final PartBuilders _builders = (
    segment: (context, details) {
      _built[details.type] = details;
      // What to show depends on the parts after this one, too.
      return Builder(
        builder: (context) {
          _places[details.type] = context;
          return widget.builders.segment(context, _shown(details));
        },
      );
    },
    literal: (context, text) => widget.builders.literal(context, text),
    frame: (context, states, parts) {
      _before = _parts;
      _parts = {..._built};
      _built.clear();
      _onParts();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _afterBuild();
      });
      return widget.builders.frame(context, states, parts);
    },
  );
}

/// A time that somebody types part by part.
class TypedTime extends TypedParts<RawTimeOfDay> {
  /// Creates a field for a time.
  const TypedTime({
    super.key,
    required super.value,
    required super.onChanged,
    required super.builders,
    this.alwaysUse24HourFormat,
    super.semanticLabel,
    super.autofocus,
    super.onEditingComplete,
  });

  /// Whether there are 24 hours, or null for what the device says.
  final bool? alwaysUse24HourFormat;

  @override
  State<TypedTime> createState() => _TypedTimeState();
}

class _TypedTimeState extends _TypedPartsState<TypedTime, RawTimeOfDay> {
  /// Whether the hours start with 1. Then a 0 is only the start of an hour.
  bool _hasNoZero = false;

  @override
  bool get _isHalfTyped =>
      _hasNoZero &&
      _current == RawDateSegmentType.hour &&
      _numberOf(RawDateSegmentType.hour) == 0;

  @override
  Widget _buildField(BuildContext context) {
    final pattern = RawWidgetsLocalizations.of(context).timeFieldPattern(
      alwaysUse24HourFormat:
          widget.alwaysUse24HourFormat ??
          MediaQuery.alwaysUse24HourFormatOf(context),
    );
    // Without a text between them, such as the h of 15 h 30.
    final letters = pattern.replaceAll(RegExp("'[^']*'"), '');
    _hasNoZero = letters.contains(RegExp('[hk]'));
    return RawTimeField(
      value: _given,
      onChanged: widget.onChanged == null ? null : _onChanged,
      segmentBuilder: _builders.segment,
      literalBuilder: _builders.literal,
      frameBuilder: _builders.frame,
      alwaysUse24HourFormat: widget.alwaysUse24HourFormat,
      semanticLabel: widget.semanticLabel,
      autofocus: widget.autofocus,
      onEditingComplete: widget.onEditingComplete,
    );
  }
}

/// A date that somebody types part by part.
///
/// ui_core only takes a day that is in the month and in the year which are
/// there at that moment. So nobody could type February 29, as the first digit
/// of the year is not a leap year, and 31.03. became 01.03. if it was April
/// before.
/// This keeps the day that somebody means until the rest is there.
///
/// It also knows what somebody means with a year of two digits. For ui_core,
/// that is one from about 2000 years ago.
class TypedDate extends TypedParts<DateTime> {
  /// Creates a field for a day.
  const TypedDate({
    super.key,
    required super.value,
    required super.onChanged,
    required super.builders,
    required this.firstYear,
    required this.lastYear,
    super.semanticLabel,
    super.autofocus,
    super.onEditingComplete,
  });

  /// The first year that the app takes, and the last one. Somebody can type any
  /// other one, too.
  final int firstYear, lastYear;

  @override
  State<TypedDate> createState() => _TypedDateState();
}

class _TypedDateState extends _TypedPartsState<TypedDate, DateTime> {
  static const _year = RawDateSegmentType.year;
  static const _month = RawDateSegmentType.month;
  static const _day = RawDateSegmentType.day;

  /// The day that somebody means, if they have typed it, or type the year.
  int? _meantDay;

  /// The first digit of a day, while a second one can follow.
  String _typed = '';

  /// The year and the month that ui_core has.
  (int?, int?) _rest = (null, null);

  /// The day that it has. If it has another one in the next build, somebody has
  /// changed that, and not with a digit that this has counted.
  int? _lastDay;

  /// Whether it still has the date that it has got from here.
  bool _isGiven = false;

  /// Whether somebody has typed a digit of the month or of the year since then.
  /// The day is only another one because of that.
  bool _isOther = false;

  /// Whether somebody has changed the part that has the focus.
  bool _isTouched = false;

  /// The part that gets the focus after this build.
  RawDateSegmentType? _goTo;

  /// What ui_core has to take in the next build.
  DateTime? _correction;

  @override
  DateTime? get _value => switch (widget.value) {
    final date? => DateTime(date.year, date.month, date.day),
    null => null,
  };

  @override
  void _start() {
    super._start();
    _meantDay = null;
    _correction = null;
    _typed = '';
  }

  @override
  void _give(DateTime? value) {
    _said = value;
    _lastDay = value?.day;
    _isGiven = true;
    // It ignores the seconds, but it notices that they are other ones.
    _given = value?.copyWith(second: _given?.second == 1 ? 2 : 1);
  }

  static int _daysIn(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  /// How many days ui_core takes at the moment.
  int get _days {
    final (year, month) = _rest;
    return _daysIn(year ?? 2000, month ?? 1);
  }

  /// Whether this can be the day in the end, if somebody is [at] this part now
  /// and types all that follow.
  bool _canBe(int day, RawDateSegmentType? at) {
    final (_, month) = _rest;
    if (month == null || !_isDone(_month, at)) return day <= 31;
    return day <= _days || !_isDone(_year, at) && day <= _daysIn(2000, month);
  }

  bool _isDone(RawDateSegmentType part, RawDateSegmentType? at) {
    if (at == null) return true;
    if (at == part) return _isTouched && !_isHalfTyped;
    final order = [..._parts.keys];
    return order.indexOf(part) < order.indexOf(at);
  }

  @override
  bool get _isHalfTyped => switch (_current) {
    // With the enter key, ui_core takes any year.
    _year =>
      _numberOf(_year) != null &&
          _parts[_year]!.text.length < 4 &&
          _numberOf(_year) != _said?.year,
    final part? => _numberOf(part) == 0,
    null => false,
  };

  @override
  DateTime? _meant(DateTime? said) => said == null
      ? null
      : _dateOf(said.year, said.month, _meantDay ?? said.day);

  @override
  DateTime? get _unfinished =>
      switch ((_current, _rest, _meantDay ?? _numberOf(_day))) {
        (_year, (final year?, final month?), final day?) => _dateOf(
          year,
          month,
          day,
        ),
        _ => null,
      };

  /// With a year of two digits, if no year that the app takes starts with them.
  @override
  bool get _isClear => switch ((_current, _parts[_year], _numberOf(_year))) {
    (_year, RawDateSegmentDetails(:final text), final year?)
        when text.length == 2 =>
      year < widget.firstYear ~/ 100 || year > widget.lastYear ~/ 100,
    _ => false,
  };

  /// The date that somebody means with these numbers.
  DateTime _dateOf(int year, int month, int day) {
    final fullYear = _fullYear(year);
    // Not a copy: in some places, a day can start at 1:00.
    return DateTime(fullYear, month, min(day, _daysIn(fullYear, month)));
  }

  /// The year that somebody means with one or two digits.
  int _fullYear(int year) {
    final TypedDate(:firstYear, :lastYear) = widget;
    if (year > 99 || year >= firstYear) return year;
    // As usual, that is one from 80 years ago to 20 years from now. But if the
    // app only takes another one, it is that.
    final latest = DateTime.now().year + 20;
    final usual = latest - (latest - year) % 100;
    return [usual, usual - 100, usual + 100].firstWhere(
      (year) => year >= firstYear && year <= lastYear,
      orElse: () => usual,
    );
  }

  @override
  RawDateSegmentDetails _shown(RawDateSegmentDetails details) {
    final day = _meantDay;
    if (details.type != _day || day == null || day == _numberOf(_day)) {
      return details;
    }
    return RawDateSegmentDetails(
      type: _day,
      text: RawWidgetsLocalizations.of(context).formatDecimal(day),
      isPlaceholder: false,
      states: details.states,
    );
  }

  /// Counts what somebody types with a key at the part with this [focus],
  /// before ui_core gets it. If this is true, it must not get it.
  bool _count(FocusNode focus, String character, {required bool isNext}) {
    final typed = isNext ? _typed : '';
    _typed = '';
    final digit = switch (character.codeUnits) {
      [final unit] when unit >= 0x30 && unit <= 0x39 => unit - 0x30,
      [final unit] => unit - _zeroOf(context),
      _ => -1,
    };
    final isDigit = digit >= 0 && digit <= 9;
    final isDay = DateTyping._detailsOf(focus)?.type == _day;
    // Any other key at the day, such as an arrow, changes the day itself.
    if (isDigit != isDay) _isOther = isDigit;
    if (!isDigit || !isDay) return false;
    // With some tools, all keys come before the parts can show the first one.
    if (_said case final said?) _rest = (said.year, said.month);
    final both = int.parse('$typed$digit');
    final isFirst = typed.isEmpty || !_canBe(both, _day);
    final day = _meantDay = isFirst ? digit : both;
    if (day > _days) {
      setState(() {});
      _focus(_next);
      return true;
    }
    _lastDay = day;
    if (isFirst) {
      _typed = '$digit';
      // It would go on from the 3 of 31 if it is February.
      if (_isTooEarly(digit)) scheduleMicrotask(focus.requestFocus);
    }
    return false;
  }

  /// Whether a second digit can follow this one, but not for ui_core.
  bool _isTooEarly(int digit) => digit * 10 > _days && _canBe(digit * 10, _day);

  @override
  void _onParts() {
    final at = _current;
    bool hasChanged(RawDateSegmentType part) =>
        _numberOf(part) != _numberOf(part, _before);
    final lastDay = _lastDay, typed = _typed, isOther = _isOther;
    _isOther = false;
    _rest = (_numberOf(_year), _numberOf(_month));
    if (at != _day) _typed = '';
    _isTouched =
        at != null &&
        (hasChanged(at) ||
            _isTouched && at == _TypedPartsState._currentIn(_before));
    // While somebody types it, the part shows that, and not what it has got.
    final day = _lastDay = switch (_said) {
      final said? when _isGiven && at == _day => said.day,
      _ => _numberOf(_day),
    };
    if (day == null) {
      _meantDay = null;
    } else if (day != lastDay &&
        !isOther &&
        // It is the last day of a month that is shorter.
        !(day == _days && (hasChanged(_month) || hasChanged(_year)))) {
      _onDay(day, typed);
    } else if (at == _year && hasChanged(_year)) {
      _meantDay ??= lastDay;
    }
    if (_meantDay case final meant? when !_canBe(meant, at)) {
      _meantDay = min(meant, _days);
    }
    if (at == null && _meantDay == day) _meantDay = null;
  }

  /// Somebody has changed the day, but not with a key. The keyboard of a phone
  /// doesn't say which digits they type, but the parts show that.
  void _onDay(int day, String typed) {
    _meantDay = day;
    final isHere = _current == _day;
    if (_TypedPartsState._currentIn(_before) != _day || day > 9) return;
    final both = int.parse('$typed$day');
    if (both > _days && _canBe(both, _day)) {
      _meantDay = both;
      if (!isHere) return;
      _goTo = _next;
      // If ui_core still has the 0 of 30 then, it takes the day away.
      if (_rest case (final year?, final month?)) {
        _correction = DateTime(year, month, _days);
      }
    } else if (isHere) {
      // If both digits fit, but only one is there, a screen reader has made it.
      _typed = typed.isEmpty || both > _days ? '$day' : '';
    } else if (typed.isEmpty && _isTooEarly(day)) {
      _typed = '$day';
      _goTo = _day;
    }
  }

  /// The part after the day.
  RawDateSegmentType? get _next =>
      _parts.keys.skipWhile((part) => part != _day).elementAtOrNull(1);

  @override
  void _afterBuild() {
    super._afterBuild();
    if (_correction != null) return setState(() {});
    _focus(_goTo);
    _goTo = null;
    // Now ui_core has to know it, too, also for a screen reader.
    final meant = _meant(_said);
    if (meant != _said && _current != _day && !_isHalfTyped) {
      setState(() => _correction = meant);
    }
  }

  @override
  void _onChanged(DateTime? value) {
    _isGiven = false;
    _correction = null;
    super._onChanged(value);
  }

  @override
  Widget _buildField(BuildContext context) {
    if (_correction case final date?) {
      _correction = null;
      _give(date);
    }
    return RawDateField(
      value: _given,
      onChanged: widget.onChanged == null ? null : _onChanged,
      segmentBuilder: _builders.segment,
      literalBuilder: _builders.literal,
      frameBuilder: _builders.frame,
      semanticLabel: widget.semanticLabel,
      autofocus: widget.autofocus,
      onEditingComplete: widget.onEditingComplete,
    );
  }
}
