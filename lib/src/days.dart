import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/turning.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What the parts of a calendar look like, on top of the theme.
@immutable
class DayStyles {
  /// Creates the styles of a calendar.
  const DayStyles({this.title, this.weekday, this.day, this.range});

  /// On top of [StyledThemeData.calendarTitle].
  final Style? title;

  /// On top of [StyledThemeData.calendarWeekday].
  final Style? weekday;

  /// On top of [StyledThemeData.calendarDay].
  final Style? day;

  /// On top of [StyledThemeData.calendarRange].
  final Style? range;
}

/// Knows which month there is, and what is chosen.
///
/// Each month has six weeks. So all of them are equally high, and the arrows
/// stay below the finger, also if the calendar opens above a field.
class DaysController extends RawCalendarController {
  /// Creates a controller for a calendar.
  DaysController({
    required super.firstDate,
    required super.lastDate,
    super.mode,
    super.initialMonth,
    super.selectedDate,
    super.selectedRange,
    super.selectable,
    super.currentDate,
  });

  @override
  List<List<DateTime>> weeksOf(DateTime month, int firstWeekday) {
    final weeks = super.weeksOf(month, firstWeekday);
    while (weeks.length < 6) {
      weeks.add([
        for (final DateTime(:year, :month, :day) in weeks.last)
          DateTime(year, month, day + 7),
      ]);
    }
    return weeks;
  }
}

/// The days of one or more months, without a box around them.
class Days extends StatelessWidget {
  /// Creates the days for a [controller].
  const Days({
    super.key,
    required this.controller,
    required this.onChanged,
    this.months = 1,
    this.markOf,
    this.styles = const DayStyles(),
    this.focusNode,
    this.autofocus = false,
  });

  /// Knows which month there is, and what is chosen.
  final DaysController controller;

  /// Called with a day after the [controller] has taken it. Without this,
  /// nothing here can be used.
  final ValueChanged<DateTime>? onChanged;

  /// How many months there are.
  final int months;

  /// Says what is special about a day.
  final String? Function(DateTime day)? markOf;

  /// What the parts look like.
  final DayStyles styles;

  /// The focus of the days.
  final FocusNode? focusNode;

  /// Whether the days have the focus at the start.
  final bool autofocus;

  /// The space between two months.
  static const _gap = 24.0;

  /// The space around the look of a day.
  static const _around = EdgeInsets.all(2);

  /// How wide everything is where nothing limits it.
  static double widthOf(BuildContext context, {int months = 1}) =>
      months * _monthWidth(context) + (months - 1) * _gap;

  static double _monthWidth(BuildContext context) =>
      7 *
      max(
        BaseLook.of(context).target,
        max(40, _sizeOfDay(context) + _around.horizontal),
      );

  /// How large a day is. It grows along with its number.
  static double _sizeOfDay(BuildContext context) {
    final fontSize = lettersOf(context).fontSize ?? 14;
    return max(36, MediaQuery.textScalerOf(context).scale(fontSize) * 1.5);
  }

  /// The days that are connected: those of a range, or of what would be one if
  /// somebody chose the day below the mouse.
  RawDateRange? get _range {
    final range = switch (controller.selectedRange) {
      final range? when range.isComplete => range,
      _ => controller.preview,
    };
    return range == null || range.dayCount < 2 ? null : range;
  }

  /// The weeks of a [month] that have any days in it. Beside each other, two
  /// months would have the same days twice, so they don't have any others.
  List<List<DateTime>> _weeksOf(DateTime month, int firstWeekday) => [
    for (final week in controller.weeksOf(month, firstWeekday))
      if (months == 1 || week.any((day) => day.month == month.month)) week,
  ];

  String _nameOf(DateTime day, RawWidgetsLocalizations words) => [
    words.formatFullDate(day),
    if (day == controller.currentDate) words.currentDateLabel,
    if (day == controller.selectedRange?.start) words.dateRangeStartLabel,
    if (day == controller.selectedRange?.end) words.dateRangeEndLabel,
    ?markOf?.call(day),
  ].join(', ');

  Style _lookOfDay(
    BuildContext context, {
    bool isOutside = false,
    bool isToday = false,
    bool isInRange = false,
    Set<WidgetState> states = const {},
  }) {
    final page = BaseLook.of(context), size = _sizeOfDay(context);
    // Its number has to be easy to read on what connects the days, too.
    final base = isInRange ? page.inside(_lookOfRange(context)) : page;
    return lookOf(
      context,
      base: base,
      plain: Style(
        width: size,
        height: size,
        color: base.tint(0),
        shape: base.corners(),
        textStyle: TextStyle(
          color: isOutside
              ? base.tint(0.62)
              : isToday
              ? base.accentText
              : base.ink,
          fontWeight: isToday ? FontWeight.w700 : null,
        ),
        motion: base.motion,
        focused: base.focusRing,
        selected: isOutside
            ? Style(color: base.accent.withValues(alpha: 0.35))
            : Style(
                color: base.accent,
                textStyle: TextStyle(
                  color: base.onAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.calendarDay,
      own: styles.day,
      states: states,
      answersTo: answersToPress,
    );
  }

  Widget _day(
    BuildContext context,
    RawCalendarDayDetails day,
    Set<WidgetState> states,
  ) {
    final shown = onChanged == null
        ? states.difference(const {WidgetState.disabled})
        : states;
    return Center(
      heightFactor: 1,
      child: Padding(
        padding: _around,
        child: Part(
          look: _lookOfDay(
            context,
            isOutside: !day.inMonth,
            isToday: day.isToday,
            isInRange: _range?.contains(day.date) ?? false,
            states: shown,
          ),
          states: shown,
          child: _Number(
            day.label,
            isToday: day.isToday,
            isMarked: markOf == null ? null : markOf!(day.date) != null,
          ),
        ),
      ),
    );
  }

  Widget _title(BuildContext context, DateTime month) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        motion: base.motion,
      ),
      kind: (theme) => theme.titles,
      part: (theme) => theme.calendarTitle,
      own: styles.title,
    );
    final name = RawWidgetsLocalizations.of(context).formatMonthYear(month);
    return Part(
      look: look,
      child: Center(
        heightFactor: 1,
        child: Changing(
          value: name,
          order: _numberOf(month),
          motion: base.slowMotion,
          child: _Fitting(Text(name)),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, int index, DateTime month) {
    final words = RawWidgetsLocalizations.of(context);
    Widget arrow(int way, {required bool isThere}) => Expanded(
      child: Center(
        heightFactor: 1,
        child: !isThere
            ? null
            : InnerButton(
                icon: StyledGlyph(
                  way < 0 ? RawGlyph.chevronStart : RawGlyph.chevronEnd,
                ),
                semanticLabel: way < 0
                    ? words.previousMonthTooltip
                    : words.nextMonthTooltip,
                onPressed:
                    onChanged != null &&
                        (way < 0
                            ? controller.canGoBack
                            : controller.canGoForward(months))
                    ? () => controller.turn(way)
                    : null,
                // If nothing can be used, all of it is pale already.
                style: onChanged == null
                    ? const Style(disabled: Style(opacity: 1))
                    : null,
              ),
      ),
    );
    // The arrows come before the days, as in every other calendar.
    return FocusTraversalOrder(
      order: const NumericFocusOrder(0),
      // Each arrow is above the middle of the days below it.
      child: Row(
        children: [
          arrow(-1, isThere: index == 0),
          Expanded(flex: 5, child: _title(context, month)),
          arrow(1, isThere: index == months - 1),
        ],
      ),
    );
  }

  Widget _weekdays(BuildContext context, int firstWeekday) {
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    return ExcludeSemantics(
      child: Part(
        look: lookOf(
          context,
          base: base,
          plain: Style(
            padding: const EdgeInsets.symmetric(vertical: 4),
            textStyle: TextStyle(fontSize: 12, color: base.tint(0.66)),
            motion: base.motion,
          ),
          part: (theme) => theme.calendarWeekday,
          own: styles.weekday,
        ),
        child: Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  heightFactor: 1,
                  child: _Fitting(
                    Text(
                      words.formatShortWeekday((firstWeekday - 1 + i) % 7 + 1),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// A bar over several days, with corners like those of a [day].
  static ShapeBorder _barLike(ShapeBorder? day) => switch (day) {
    RoundedRectangleBorder() ||
    RoundedSuperellipseBorder() ||
    ContinuousRectangleBorder() ||
    BeveledRectangleBorder() => day!,
    // Everything else, such as a circle, would only be in its middle.
    _ => const StadiumBorder(),
  };

  Style _lookOfRange(BuildContext context) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: Style(
        color: base.accentLine.withValues(alpha: 0.15),
        shape: _barLike(_lookOfDay(context).shape),
        motion: base.motion,
        hidden: const Style(opacity: 0),
      ),
      part: (theme) => theme.calendarRange,
      own: styles.range,
    );
  }

  /// What connects the days of a range, behind each week.
  Widget _bands(BuildContext context, DateTime month, int firstWeekday) {
    final look = _lookOfRange(context), day = _lookOfDay(context);
    final range = _range;
    return Column(
      children: [
        for (final week in _weeksOf(month, firstWeekday))
          Expanded(
            child: _Band(
              look: look,
              day: Size(day.width ?? 0, day.height ?? 0),
              places: [
                for (final (index, day) in week.indexed)
                  if ((range?.contains(day) ?? false) &&
                      (months == 1 || day.month == month.month))
                    index,
              ],
            ),
          ),
      ],
    );
  }

  Widget _month(BuildContext context, int index, Widget days) {
    final month = DateTime(
      controller.month.year,
      controller.month.month + index,
    );
    final firstWeekday = RawWidgetsLocalizations.of(context).firstDayOfWeek;
    final weeks = _weeksOf(month, firstWeekday).length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _header(context, index, month),
        _weekdays(context, firstWeekday),
        // A screen reader reads all days of a month before those of the one
        // beside it.
        Semantics(
          container: true,
          child: Turning(
            page: _numberOf(month),
            motion: BaseLook.of(context).slowMotion,
            gap: _gap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (controller.mode == RawCalendarMode.range)
                  Stack(
                    children: [
                      Positioned.fill(
                        child: _bands(context, month, firstWeekday),
                      ),
                      days,
                    ],
                  )
                else
                  days,
                // Without the days of other months, there can be less than
                // six.
                for (var i = weeks; i < 6; i++) _emptyWeek(context),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyWeek(BuildContext context) => Visibility(
    visible: false,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: RawTapTargetPadding(
      child: Padding(
        padding: _around,
        child: Part(look: _lookOfDay(context)),
      ),
    ),
  );

  static int _numberOf(DateTime month) => month.year * 12 + month.month;

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    return ExcludeFocus(
      excluding: onChanged == null,
      child: RawCalendarDatePicker(
        controller: controller,
        months: months,
        focusNode: focusNode,
        autofocus: autofocus,
        onChanged: onChanged,
        dayLabel: (day) => _nameOf(day, words),
        showOutsideDays: months == 1,
        dayBuilder: _day,
        // These two stay where they are, while the days move.
        headerBuilder: (_, _) => const SizedBox.shrink(),
        weekdayBuilder: (_, _, _) => const SizedBox.shrink(),
        // A screen reader says the names of the months when they change.
        monthsBuilder: (context, all) => Semantics(
          // In a browser, this would be the header of the whole page.
          header: !kIsWeb,
          headingLevel: kIsWeb ? null : usualHeadingLevel,
          liveRegion: true,
          child: SizedBox(
            width: widthOf(context, months: months),
            child: months == 1
                ? _month(context, 0, all.single)
                : Wrap(
                    alignment: WrapAlignment.center,
                    spacing: _gap,
                    runSpacing: _gap,
                    children: [
                      for (final (index, days) in all.indexed)
                        SizedBox(
                          width: _monthWidth(context),
                          child: _month(context, index, days),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// A text that gets smaller where it has too little space.
class _Fitting extends StatelessWidget {
  const _Fitting(this.child);

  final Text child;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: DefaultTextStyle.merge(softWrap: false, child: child),
  );
}

/// The number of a day, with a line below it for today, and a dot for whatever
/// is special about it.
class _Number extends StatelessWidget {
  const _Number(this.text, {required this.isToday, required this.isMarked});

  final String text;
  final bool isToday;

  /// Whether there is something special, or null if that is never so.
  final bool? isMarked;

  @override
  Widget build(BuildContext context) {
    final marks = [
      if (isToday) const _Mark(width: 12, height: 2),
      if (isMarked case final isMarked?)
        MovingBox(
          style: Style(
            motion: BaseLook.of(context).popMotion,
            hidden: closedLookIn(context, const Style(opacity: 0, scale: 0)),
          ),
          startsHidden: false,
          hidden: !isMarked,
          child: const _Mark(width: 4, height: 4),
        ),
    ];
    if (marks.isEmpty) return Center(child: _Fitting(Text(text)));
    return Stack(
      alignment: Alignment.center,
      children: [
        _Fitting(Text(text)),
        Align(
          alignment: const Alignment(0, 0.8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 3,
              children: marks,
            ),
          ),
        ),
      ],
    );
  }
}

/// Something below the number of a day, in the color of that.
class _Mark extends StatelessWidget {
  const _Mark({required this.width, required this.height});

  final double width, height;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: DefaultTextStyle.of(context).style.color,
        shape: const StadiumBorder(),
      ),
    ),
  );
}

/// What connects the days of a range in one week.
class _Band extends StatefulWidget {
  const _Band({required this.look, required this.day, required this.places});

  final Style look;

  /// How large a day is.
  final Size day;

  /// Which days of the week it connects, from 0 to 6.
  final List<int> places;

  @override
  State<_Band> createState() => _BandState();
}

class _BandState extends State<_Band> {
  /// Where it is, or where it was before it faded out.
  late List<int> _places;

  /// Whether nobody can see it any more.
  late bool _isGone;

  /// Whether it has just come back.
  bool _isNew = false;

  @override
  void initState() {
    super.initState();
    _places = widget.places;
    _isGone = _places.isEmpty;
  }

  @override
  void didUpdateWidget(_Band oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.places.isEmpty) return;
    _places = widget.places;
    _isNew = _isGone;
    _isGone = false;
  }

  @override
  Widget build(BuildContext context) {
    final _Band(:look, :day) = widget;
    return Gliding(
      places: [
        _places.firstOrNull?.toDouble() ?? 0,
        _places.lastOrNull?.toDouble() ?? 0,
        // The days grow along with it.
        day.width,
        day.height,
      ],
      areNew: _isNew,
      motion: look.motion,
      builder: (context, places) => CustomSingleChildLayout(
        delegate: _BandPlace(places, Directionality.of(context)),
        child: MovingBox(
          style: look,
          startsHidden: false,
          hidden: widget.places.isEmpty,
          onEnd: widget.places.isEmpty ? () => _isGone = true : null,
        ),
      ),
    );
  }
}

/// Puts a band behind the days that it connects, from the edge of the first
/// one to the edge of the last one.
class _BandPlace extends SingleChildLayoutDelegate {
  _BandPlace(this.places, this.direction) : super(relayout: places);

  /// The first and the last day, and how wide and how high a day is.
  final Glide places;
  final TextDirection direction;

  Rect _rectIn(Size size) {
    final [first, last, dayWidth, dayHeight] = places.values;
    final column = size.width / 7;
    final beside = max(0.0, column - dayWidth) / 2;
    final width = max(0.0, (last - first + 1) * column - 2 * beside);
    final start = first * column + beside;
    final height = min(dayHeight, size.height);
    return Rect.fromLTWH(
      direction == TextDirection.ltr ? start : size.width - start - width,
      (size.height - height) / 2,
      width,
      height,
    );
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(_rectIn(constraints.biggest).size);

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      _rectIn(size).topLeft;

  /// The places may have changed without telling it.
  @override
  bool shouldRelayout(_BandPlace oldDelegate) => true;
}
