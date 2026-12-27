import 'package:animated_styled_ui/src/calendar_field.dart';
import 'package:animated_styled_ui/src/flowing.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:flutter/widgets.dart';

/// The state of a [CalendarField] for a day and a [B], such as a time. The app
/// only gets a [V] with both of them.
abstract class PairFieldState<
  W extends CalendarField,
  V extends Object,
  B extends Object
>
    extends CalendarFieldState<W, V> {
  /// What somebody has typed so far.
  DateTime? first;

  /// The second part of that.
  B? second;

  /// Takes what the app says apart.
  (DateTime?, B?) apart(V? value);

  /// Puts both parts together. If they can't belong together, this is null.
  V? together(DateTime first, B second);

  /// What the app gets, if there are both parts.
  V? get both => switch ((first, second)) {
    (final first?, final second?) => together(first, second),
    _ => null,
  };

  /// What the app has said last.
  V? _heard;

  @override
  void initState() {
    super.initState();
    _heard = value;
    forget();
  }

  @override
  void didUpdateWidget(W oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The app only repeats what somebody types.
    if (value != _heard && value != both) forget();
    _heard = value;
  }

  @override
  void forget() {
    final (first, second) = apart(value);
    this.first = first;
    this.second = second;
  }

  /// Remembers what somebody has typed, and tells the app if it is something
  /// else for it.
  void typePart(VoidCallback remember) {
    final before = both;
    setState(remember);
    if (both != before) type(both);
  }

  @override
  double get usualWidth => 320;

  /// The [first] part and the [second] one, and what is [between] them. If
  /// there is too little space, the second one is below the first one.
  Widget buildPair(
    BuildContext context, {
    required Widget first,
    required Widget between,
    required Widget second,
  }) => Flowing(
    motion: BaseLook.of(context).motion,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: first),
          between,
        ],
      ),
      second,
    ],
  );
}
