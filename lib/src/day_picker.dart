import 'package:animated_styled_ui/src/days.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A calendar without a box around it, where somebody chooses one day or a
/// range.
///
/// What is chosen is always what the app says. Only the first day of a new
/// range is known just here, until there is also a last one.
class DayPicker extends StatefulWidget {
  /// Creates a calendar.
  const DayPicker({
    super.key,
    required this.isRange,
    required this.values,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.months = 1,
    this.isDateEnabled,
    this.markOf,
    this.currentDate,
    this.initialMonth,
    this.onMonthChanged,
    this.styles = const DayStyles(),
    this.focusNode,
    this.autofocus = false,
  });

  /// Whether somebody chooses a range. If not, only the start of [values]
  /// counts.
  final bool isRange;

  /// What is chosen.
  final RawDateRange? values;

  /// Called with a new day, or with a new range once it has both ends. Without
  /// it, nothing here can be used.
  final ValueChanged<RawDateRange>? onChanged;

  /// The first and the last day that somebody can choose.
  final DateTime? firstDate, lastDate;

  /// How many months there are.
  final int months;

  /// Whether somebody can choose a day.
  final bool Function(DateTime day)? isDateEnabled;

  /// Says what is special about a day.
  final String? Function(DateTime day)? markOf;

  /// The day that is today.
  final DateTime? currentDate;

  /// The month that is there at the start.
  final DateTime? initialMonth;

  /// Called with the first month that is there after it has changed.
  final ValueChanged<DateTime>? onMonthChanged;

  /// What the parts look like.
  final DayStyles styles;

  /// The focus of the days.
  final FocusNode? focusNode;

  /// Whether the days have the focus at the start.
  final bool autofocus;

  /// The first and the last day if nobody says anything else.
  static final firstDay = DateTime(1900), lastDay = DateTime(2100, 12, 31);

  @override
  State<DayPicker> createState() => _DayPickerState();
}

class _DayPickerState extends State<DayPicker> {
  late DaysController _controller = _create(_values)..addListener(_onMoved);

  /// The month that the app knows about.
  late DateTime _month;

  /// Whether somebody has chosen something that the app perhaps doesn't want.
  bool _isTold = false;

  DateTime get _firstDate => widget.firstDate ?? DayPicker.firstDay;
  DateTime get _lastDate => widget.lastDate ?? DayPicker.lastDay;
  DateTime get _today => widget.currentDate ?? DateTime.now();

  /// What is chosen in the calendar.
  RawDateRange? get _chosen => widget.isRange
      ? _controller.selectedRange
      : switch (_controller.selectedDate) {
          final day? => RawDateRange(day),
          null => null,
        };

  /// What the app says about that.
  RawDateRange? get _values => switch (widget.values) {
    final values? when !widget.isRange => RawDateRange(values.start),
    final values => values,
  };

  RawCalendarMode get _mode =>
      widget.isRange ? RawCalendarMode.range : RawCalendarMode.single;

  DaysController _create(RawDateRange? chosen, {DateTime? month}) =>
      DaysController(
        firstDate: _firstDate,
        lastDate: _lastDate,
        mode: _mode,
        initialMonth: month ?? widget.initialMonth,
        selectedDate: widget.isRange ? null : chosen?.start,
        selectedRange: widget.isRange ? chosen : null,
        selectable: (day) =>
            widget.onChanged != null &&
            (widget.isDateEnabled?.call(day) ?? true),
        currentDate: _today,
      );

  /// Does what the app says. Most of that can't change in a controller, so it
  /// gets a new one then, which stays at the same place.
  void _update({required bool isNew}) {
    final last = _controller, values = _values;
    var chosen = _chosen;
    final isHalf = widget.isRange && chosen != null && !chosen.isComplete;
    if (isNew || !isHalf) chosen = values;
    if (chosen == _chosen &&
        last.mode == _mode &&
        _isSameDay(last.firstDate, _firstDate) &&
        _isSameDay(last.lastDate, _lastDate) &&
        _isSameDay(last.currentDate, _today)) {
      return;
    }
    _controller = _create(chosen, month: last.month)
      ..focus(
        isNew && chosen != null ? chosen.start : last.focusedDay,
        months: widget.months,
      )
      ..addListener(_onMoved);
    last.dispose();
    if (_controller.month == _month) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onMoved();
    });
  }

  static bool _isSameDay(DateTime one, DateTime other) =>
      one.year == other.year &&
      one.month == other.month &&
      one.day == other.day;

  void _onMoved() {
    if (_controller.month == _month) return;
    _month = _controller.month;
    widget.onMonthChanged?.call(_month);
  }

  void _onChanged(DateTime day) {
    // The enter key also comes here for a day that nobody can choose.
    if (!_controller.isSelectable(day)) return;
    // It can be a day of the next month.
    _controller.focus(day, months: widget.months);
    final chosen = _chosen;
    if (chosen == null || widget.isRange && !chosen.isComplete) return;
    widget.onChanged?.call(chosen);
    // The app can say that until then. Before the next frame, somebody can
    // already tap on another day, which needs a controller that is still there.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _isTold = true);
    });
  }

  @override
  void initState() {
    super.initState();
    _month = _controller.month;
  }

  @override
  void didUpdateWidget(DayPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update(
      isNew:
          widget.values != oldWidget.values ||
          widget.isRange != oldWidget.isRange,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isTold) _update(isNew: false);
    _isTold = false;
    return Days(
      controller: _controller,
      onChanged: widget.onChanged == null ? null : _onChanged,
      months: widget.months,
      markOf: widget.markOf,
      styles: widget.styles,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
    );
  }
}
