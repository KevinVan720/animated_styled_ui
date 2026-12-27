import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/wheels.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Chooses one of some options by turning a wheel. This is good for options
/// that have an order, such as the days of a week.
///
/// ```dart
/// StyledWheelPicker(
///   options: const {1: 'Monday', 2: 'Tuesday', 3: 'Wednesday'},
///   value: day,
///   onChanged: (day) => setState(() => this.day = day),
///   semanticLabel: 'Day',
/// )
/// ```
///
/// Somebody can drag it, tap on an option, or type its first letters.
///
/// It is as wide as it can be, or 240 where nothing limits it. With
/// [Style.width], you can change that.
class StyledWheelPicker<T> extends StatelessWidget {
  /// Creates a wheel.
  const StyledWheelPicker({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.isOptionEnabled,
    this.isLooping = false,
    this.visibleCount = 5,
    this.style,
    this.itemStyle,
    this.indicatorStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(visibleCount > 0, 'There is at least one option to see.');

  /// The options, and what each one is called.
  final Map<T, String> options;

  /// The option in the middle.
  final T value;

  /// Called with each option that gets to the middle while somebody turns the
  /// wheel. Without it, the wheel is disabled.
  final ValueChanged<T>? onChanged;

  /// Whether somebody can choose an option. Without it, that is always so. The
  /// wheel never stops at one that they can't choose.
  final bool Function(T option)? isOptionEnabled;

  /// Whether the first option comes after the last one again, such as for the
  /// hours of a day.
  final bool isLooping;

  /// How many options there are to see.
  final int visibleCount;

  /// What the box around the wheel looks like, on top of
  /// [StyledThemeData.wheelPicker].
  ///
  /// If the [value] changes, the wheel turns as its [Style.motion] says. It
  /// stays with a finger that turns it.
  final Style? style;

  /// What each option looks like, on top of [StyledThemeData.wheelItem]. The
  /// one in the middle is in the state [WidgetState.selected].
  final Style? itemStyle;

  /// What is behind the option in the middle, on top of
  /// [StyledThemeData.wheelIndicator].
  final Style? indicatorStyle;

  /// What a screen reader calls the wheel.
  final String? semanticLabel;

  /// Lets you give the wheel the focus.
  final FocusNode? focusNode;

  /// Whether the wheel has the focus at the start.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    assert(
      options.containsKey(value),
      'The value of this StyledWheelPicker is $value, but there is no such '
      'option.',
    );
    final all = options.keys.toList();
    return Wheels(
      wheels: [
        RawPickerColumn(
          itemCount: all.length,
          itemLabel: (index) => options[all[index]]!,
          isItemEnabled: isOptionEnabled == null
              ? null
              : (index) => isOptionEnabled!(all[index]),
          looping: isLooping,
          semanticLabel: semanticLabel,
        ),
      ],
      rows: [all.indexOf(value)],
      onChanged: onChanged == null
          ? null
          : (rows) => onChanged!(all[rows.single]),
      visibleCount: visibleCount,
      style: style,
      itemStyle: itemStyle,
      indicatorStyle: indicatorStyle,
      focusNode: focusNode,
      autofocus: autofocus,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<T>('value', value))
      ..add(IterableProperty<T>('options', options.keys))
      ..add(FlagProperty('enabled', value: onChanged != null, ifFalse: 'off'));
  }
}
