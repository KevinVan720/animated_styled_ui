import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/outer_button.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/same_content.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A box around some things that belong together.
///
/// ```dart
/// StyledCard(
///   onPressed: open,
///   style: const Style(color: Color(0xFFEEF2FF)),
///   child: const Text('Our trip to the sea'),
/// )
/// ```
///
/// With [onPressed], all of it is one button. There can still be others in it,
/// such as one that opens a menu. A tap on those has nothing to do with the
/// card, and a screen reader finds each of them on its own.
///
/// It is as large as its [child]. To fill the whole width, give it a
/// [Style.width] of [double.infinity]. With a [Style.padding] of zero, a
/// picture in it reaches the edges, and is cut off at the corners.
class StyledCard extends StatelessWidget {
  /// Creates a box.
  const StyledCard({
    super.key,
    this.onPressed,
    this.selected,
    this.style,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  });

  /// Called for a tap, and for the enter key or the space bar. Without it, the
  /// card is only a box.
  final VoidCallback? onPressed;

  /// Whether it is chosen, for example one of several plans. With null, nobody
  /// can choose it.
  final bool? selected;

  /// What it looks like, on top of [StyledThemeData.card]. While it is chosen,
  /// it is in the state [WidgetState.selected].
  final Style? style;

  /// Lets you give the card the focus, if it has an [onPressed].
  final FocusNode? focusNode;

  /// Whether the card has the focus at the start.
  final bool autofocus;

  /// What is in the box. A screen reader reads its texts as the name of the
  /// button.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    Style look(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: plainCard(base),
      kind: (theme) => theme.boxes,
      part: (theme) => theme.card,
      own: style,
      states: states,
      answersTo: answersToPress,
    );
    Widget box(Key content, Opener opener, Set<WidgetState> states) {
      var inside = lookInside(look(states));
      if (paddingOf(context, inside) == EdgeInsets.zero) {
        inside = const Style(clipBehavior: Clip.antiAlias).merge(inside);
      }
      return Part(
        key: content,
        look: inside,
        states: states,
        ground: base.inside(inside).page,
        opener: opener,
        child: child,
      );
    }

    final facts = {if (selected ?? false) WidgetState.selected};
    return Place(
      look: look(facts),
      child: SameContent(
        builder: (context, content, opener) => switch (onPressed) {
          final onPressed? => OuterButton(
            onPressed: onPressed,
            selected: selected,
            focusNode: focusNode,
            autofocus: autofocus,
            opener: opener,
            builder: (context, states) => box(content, opener, states),
          ),
          null when selected != null => Semantics(
            container: true,
            selected: selected,
            child: box(content, opener, facts),
          ),
          null => box(content, opener, facts),
        },
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('button', value: onPressed != null, ifTrue: 'button'))
      ..add(
        DiagnosticsProperty<bool>('selected', selected, defaultValue: null),
      );
  }
}

/// The look of a box around some things.
Style plainCard(BaseLook base) => Style(
  padding: const EdgeInsets.all(16),
  color: base.surface,
  shape: base.corners(1.5),
  side: BorderSide(color: base.onSurface.withValues(alpha: 0.14)),
  textStyle: TextStyle(color: base.onSurface),
  motion: base.motion,
  focused: base.focusRing,
  selected: Style(side: BorderSide(color: base.accentLine, width: 2)),
);
