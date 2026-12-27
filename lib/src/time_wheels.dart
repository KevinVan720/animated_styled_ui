import 'dart:math' show max;

import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/scrolls_if_needed.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Wheels for the hours and the minutes, and for the half of the day where a
/// clock only has twelve hours.
class TimeWheels extends StatefulWidget {
  /// Creates wheels for a time.
  const TimeWheels({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onSubmitted,
    this.alwaysUse24HourFormat,
    this.minuteInterval = 1,
    this.visibleCount = 5,
  });

  /// The time in the middle.
  final RawTimeOfDay value;

  /// Called for each time that gets to the middle.
  final ValueChanged<RawTimeOfDay> onChanged;

  /// Called for the enter key.
  final VoidCallback onSubmitted;

  /// Whether the hours go to 23. Without it, the device decides that, or the
  /// language.
  final bool? alwaysUse24HourFormat;

  /// How many minutes there are between two of them.
  final int minuteInterval;

  /// How many hours there are to see.
  final int visibleCount;

  /// How wide all wheels are at most.
  static double widthOf(BuildContext context) =>
      3 * _widthOfOne(context) + 2 * _gap;

  /// The space between two wheels.
  static const _gap = 4.0;
  static double _widthOfOne(BuildContext context) => 1.7 * _heightOf(context);
  static double _heightOf(BuildContext context) =>
      max(36, MediaQuery.textScalerOf(context).scale(16) * 1.6);

  /// The last time before a [time] that the wheels have.
  static RawTimeOfDay roundedDown(RawTimeOfDay time, int minuteInterval) =>
      RawTimeOfDay(
        hour: time.hour,
        minute: time.minute - time.minute % minuteInterval,
      );

  @override
  State<TimeWheels> createState() => _TimeWheelsState();
}

/// What a wheel is for.
enum _Unit { hour, minute, half }

class _TimeWheelsState extends State<TimeWheels> {
  /// The wheels that a finger has turned, and that haven't stopped yet.
  final _turned = <_Unit>{};

  /// Shows the cursor of a mouse that turns a wheel, wherever it is.
  final _hand = OverlayPortalController();

  /// How the language of the app writes a time, without any texts in it, such
  /// as "h:mm a".
  late String _pattern;

  /// The letter for the hours: they start at 0 or at 1.
  late String _hour;

  int get _hours => _hour.startsWith(RegExp('[Hk]')) ? 24 : 12;

  /// The wheels from the start to the end.
  late List<_Unit> _units;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _readPattern();
  }

  @override
  void didUpdateWidget(TimeWheels oldWidget) {
    super.didUpdateWidget(oldWidget);
    _readPattern();
  }

  void _readPattern() {
    _pattern = RawWidgetsLocalizations.of(context)
        .timeFieldPattern(
          alwaysUse24HourFormat:
              widget.alwaysUse24HourFormat ??
              MediaQuery.alwaysUse24HourFormatOf(context),
        )
        .replaceAll(RegExp("'[^']*'"), '');
    _hour = RegExp('[HhKk]+').stringMatch(_pattern) ?? 'H';
    final half = _pattern.indexOf('a');
    _units = [
      if (half >= 0 && half < _pattern.indexOf(_hour)) _Unit.half,
      // Everybody reads the digits of a time from the left to the right.
      if (Directionality.of(context) == TextDirection.ltr) ...[
        _Unit.hour,
        _Unit.minute,
      ] else ...[
        _Unit.minute,
        _Unit.hour,
      ],
      if (half > _pattern.indexOf(_hour)) _Unit.half,
    ];
  }

  int _rowOf(_Unit unit) => switch (unit) {
    _Unit.hour => widget.value.hour % _hours,
    _Unit.minute => widget.value.minute ~/ widget.minuteInterval,
    _Unit.half => widget.value.isPm ? 1 : 0,
  };

  void _onChanged(List<int> rows) {
    var RawTimeOfDay(:hour, :minute, :isPm) = widget.value;
    for (final (index, row) in rows.indexed) {
      switch (_units[index]) {
        case _Unit.hour:
          hour = row;
        case _Unit.minute:
          minute = row * widget.minuteInterval;
        case _Unit.half:
          isPm = row == 1;
      }
    }
    if (_hours == 12) hour = hour % 12 + (isPm ? 12 : 0);
    final time = RawTimeOfDay(hour: hour, minute: minute);
    if (time != widget.value) widget.onChanged(time);
  }

  /// Somebody can take what they see before the wheel has stopped.
  bool _onScroll(_Unit unit, ScrollNotification scroll) {
    switch (scroll) {
      case ScrollStartNotification(dragDetails: _?):
        _turned.add(unit);
        _hand.show();
      case ScrollEndNotification():
        _turned.remove(unit);
        // A mouse can leave a wheel between two rows. It goes to the nearest
        // one if it is built again.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() {});
        });
      case ScrollUpdateNotification(:final FixedExtentMetrics metrics)
          when _turned.contains(unit):
        _onChanged([
          for (final other in _units)
            if (other == unit)
              metrics.itemIndex % _wheelOf(unit).itemCount
            else
              _rowOf(other),
        ]);
      case _:
    }
    return false;
  }

  void _letGo(PointerEvent event) {
    if (_hand.isShowing) _hand.hide();
  }

  RawPickerColumn _wheelOf(_Unit unit) {
    final words = RawWidgetsLocalizations.of(context);
    String digits(int number, {required bool areTwo}) {
      final text = words.formatDecimal(number);
      return areTwo && number < 10 ? '${words.formatDecimal(0)}$text' : text;
    }

    return switch (unit) {
      _Unit.hour => RawPickerColumn(
        itemCount: _hours,
        itemLabel: (hour) => digits(
          // Some clocks go on to 12 or 24 instead of starting with 0.
          hour == 0 && _hour.startsWith(RegExp('[hk]')) ? _hours : hour,
          areTwo: _hour.length > 1,
        ),
        semanticLabel: words.timePickerHourLabel,
        looping: true,
      ),
      _Unit.minute => RawPickerColumn(
        itemCount: 60 ~/ widget.minuteInterval,
        itemLabel: (row) => digits(row * widget.minuteInterval, areTwo: true),
        semanticLabel: words.timePickerMinuteLabel,
        looping: 60 ~/ widget.minuteInterval > widget.visibleCount,
      ),
      _Unit.half => RawPickerColumn(
        itemCount: 2,
        itemLabel: (row) => row == 0
            ? words.anteMeridiemAbbreviation
            : words.postMeridiemAbbreviation,
        semanticLabel: words.timeFieldDayPeriodLabel,
      ),
    };
  }

  /// What is behind the row in the middle.
  Widget _middle(BuildContext context, RawPickerColumnDetails wheel) {
    final base = BaseLook.of(context);
    return Part(
      look: lookOf(
        context,
        base: base,
        plain: Style(
          color: base.tint(0.08),
          shape: base.corners(0.75),
          motion: base.motion,
          focused: base.focusLine(),
        ),
        part: (theme) => theme.wheelIndicator,
        states: wheel.states,
        answersTo: answersToPress,
      ),
      states: wheel.states,
    );
  }

  Widget _row(BuildContext context, RawPickerItemDetails row) {
    final base = BaseLook.of(context);
    final states = {
      if (row.selected) WidgetState.selected,
      if (!row.enabled) WidgetState.disabled,
    };
    return Part(
      look: lookOf(
        context,
        base: base,
        plain: Style(
          childAlignment: Alignment.center,
          textStyle: TextStyle(
            fontSize: 16,
            color: base.tint(0.62),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          motion: base.motion,
          selected: Style(
            textStyle: TextStyle(color: base.ink, fontWeight: FontWeight.w600),
          ),
        ),
        part: (theme) => theme.wheelItem,
        states: states,
      ),
      states: states,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(row.label, softWrap: false),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      for (final key in enterKeys)
        // The same key may have opened this, and still be down.
        SingleActivator(key, includeRepeats: false): widget.onSubmitted,
    },
    child: OverlayPortal(
      controller: _hand,
      overlayChildBuilder: (context) => const MouseRegion(
        cursor: SystemMouseCursors.grabbing,
        opaque: false,
        hitTestBehavior: HitTestBehavior.translucent,
      ),
      child: Listener(
        onPointerUp: _letGo,
        onPointerCancel: _letGo,
        child: OwnPlaces(child: _wheels(context)),
      ),
    ),
  );

  Widget _wheels(BuildContext context) => RawPicker(
    // With other rows, a wheel of ui_core doesn't find its place again.
    key: PartKey((_pattern, widget.minuteInterval)),
    columns: (_) => [for (final unit in _units) _wheelOf(unit)],
    selection: [for (final unit in _units) _rowOf(unit)],
    onChanged: _onChanged,
    itemExtent: TimeWheels._heightOf(context),
    visibleItemCount: widget.visibleCount,
    // Almost flat, so that all rows are easy to read.
    diameterRatio: 3,
    squeeze: 1,
    motion: rawMotionOf(BaseLook.of(context).slowMotion),
    itemBuilder: _row,
    columnBuilder: (context, wheel, rows) => Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: double.infinity,
          height: wheel.itemExtent,
          child: _middle(context, wheel),
        ),
        NotificationListener<ScrollNotification>(
          onNotification: (scroll) => _onScroll(_units[wheel.column], scroll),
          child: rows,
        ),
      ],
    ),
    layoutBuilder: (context, wheels) => FocusTraversalGroup(
      policy: OrderedTraversalPolicy(
        requestFocusCallback: FocusTraversalGroup.maybeOf(context)
            ?.requestFocusCallback,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        spacing: TimeWheels._gap,
        children: [
          for (final (index, wheel) in wheels.indexed)
            Flexible(child: _placed(context, _units[index], wheel)),
        ],
      ),
    ),
  );

  /// The hours always come before the minutes, wherever they are.
  Widget _placed(BuildContext context, _Unit unit, Widget wheel) {
    final order = switch (unit) {
      _Unit.half => _pattern.startsWith('a') ? 0.0 : 3.0,
      _Unit.hour => 1.0,
      _Unit.minute => 2.0,
    };
    return FocusTraversalOrder(
      order: NumericFocusOrder(order),
      child: Semantics(
        sortKey: OrdinalSortKey(order),
        child: SizedBox(width: TimeWheels._widthOfOne(context), child: wheel),
      ),
    );
  }
}

/// Something that only counts after somebody has said so. The buttons for that
/// are below it, and stay there if it has to scroll.
class DoneOrNot extends StatelessWidget {
  /// Creates the buttons below a [child].
  const DoneOrNot({
    super.key,
    required this.onCancel,
    required this.onDone,
    required this.child,
  });

  /// Leaves everything as it was.
  final VoidCallback onCancel;

  /// Takes what there is. If something is missing, this is null.
  final VoidCallback? onDone;

  /// What somebody can change.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    return IntrinsicWidth(
      child: ScrollsIfNeeded(
        footer: OverflowBar(
          alignment: MainAxisAlignment.end,
          overflowAlignment: OverflowBarAlignment.end,
          spacing: 8,
          overflowSpacing: 8,
          children: [
            StyledButton.plain(
              onPressed: onCancel,
              child: Text(words.cancelButtonLabel),
            ),
            StyledButton(onPressed: onDone, child: Text(words.okButtonLabel)),
          ],
        ),
        child: child,
      ),
    );
  }
}
