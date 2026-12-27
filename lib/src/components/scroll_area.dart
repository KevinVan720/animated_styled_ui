import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/scrollbar.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A part of a page that scrolls by itself, with a scrollbar.
///
/// ```dart
/// SizedBox(
///   height: 240,
///   child: StyledScrollArea(
///     semanticLabel: 'Stops',
///     child: Column(children: [for (final stop in stops) Text(stop)]),
///   ),
/// )
/// ```
///
/// It is as large as the [child], if there is enough space for that. If there
/// is less, somebody can scroll it with a finger, a wheel, the scrollbar, or
/// the keyboard.
///
/// A list with hundreds of rows should only build those that somebody can see:
///
/// ```dart
/// StyledScrollArea.builder(
///   builder: (context, controller) => ListView.builder(
///     controller: controller,
///     itemBuilder: (context, index) => Text('$index'),
///   ),
/// )
/// ```
class StyledScrollArea extends StatefulWidget {
  /// Creates a part of a page that scrolls.
  const StyledScrollArea({
    super.key,
    this.controller,
    this.axis = Axis.vertical,
    this.thumbVisibility = false,
    this.scrollbarStyle,
    this.thumbStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required Widget this.child,
  }) : builder = null;

  /// Puts a scrollbar beside a scroll view of your own, such as a [ListView].
  const StyledScrollArea.builder({
    super.key,
    this.controller,
    this.axis = Axis.vertical,
    this.thumbVisibility = false,
    this.scrollbarStyle,
    this.thumbStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required Widget Function(BuildContext context, ScrollController controller)
    this.builder,
  }) : child = null;

  /// Lets you scroll it, and knows how far it is scrolled.
  final ScrollController? controller;

  /// Whether it goes down or to the side.
  final Axis axis;

  /// Whether the scrollbar is always there, beside the content. Otherwise, it
  /// only appears in front of it while something scrolls, or with a mouse.
  final bool thumbVisibility;

  /// What the track of the scrollbar looks like, on top of
  /// [StyledThemeData.scrollbar]. Its [Style.width] is how thick it is, also if
  /// it lies on its side.
  final Style? scrollbarStyle;

  /// What moves in it, on top of [StyledThemeData.scrollbarThumb].
  final Style? thumbStyle;

  /// What a screen reader calls this part of the page.
  final String? semanticLabel;

  /// Lets you give it the focus, if there is anything to scroll.
  final FocusNode? focusNode;

  /// Whether it has the focus at the start.
  final bool autofocus;

  /// What scrolls.
  final Widget? child;

  /// Builds a scroll view with this controller.
  final Widget Function(BuildContext context, ScrollController controller)?
  builder;

  @override
  State<StyledScrollArea> createState() => _StyledScrollAreaState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<Axis>('axis', axis, defaultValue: Axis.vertical))
      ..add(
        FlagProperty(
          'thumbVisibility',
          value: thumbVisibility,
          ifTrue: 'scrollbar is always visible',
        ),
      )
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _StyledScrollAreaState extends State<StyledScrollArea> {
  ScrollController? _own;

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller =
        widget.controller ??
        (_own ??= ScrollController(keepScrollOffset: remembersPlace(context)));
    return WithScrollbar(
      controller: controller,
      axis: widget.axis,
      isAlwaysVisible: widget.thumbVisibility,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      semanticLabel: widget.semanticLabel,
      style: widget.scrollbarStyle,
      thumbStyle: widget.thumbStyle,
      child: switch (widget.builder) {
        final builder? => Builder(
          builder: (context) => builder(context, controller),
        ),
        null => SingleChildScrollView(
          controller: controller,
          scrollDirection: widget.axis,
          // Others in there have the scrollbars of the app.
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context),
            child: widget.child!,
          ),
        ),
      },
    );
  }
}
