import 'package:animated_styled_ui/src/changing_parts.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// What there is to see while a list or a page has nothing in it yet.
///
/// ```dart
/// StyledEmptyState(
///   icon: const Icon(bookIcon),
///   title: 'No books yet',
///   message: 'Books that you save appear here.',
///   actions: [
///     StyledButton(onPressed: addBook, child: const Text('Add a book')),
///   ],
/// )
/// ```
///
/// It is in the middle of the space that it gets. With a
/// [Style.selfAlignment], it is somewhere else. If there is too little space,
/// such as above a keyboard, it scrolls.
///
/// While something loads, or if that fails, use a `StyledStatusView`.
class StyledEmptyState extends StatelessWidget {
  /// Creates a message for an empty place.
  const StyledEmptyState({
    super.key,
    this.icon,
    required this.title,
    this.message,
    this.actions = const [],
    this.style,
    this.titleStyle,
  });

  /// What is above the title, such as an [Icon].
  final Widget? icon;

  /// What is missing.
  final String title;

  /// Why that is, or what somebody can do about it.
  final String? message;

  /// The buttons below the texts. The most important one is the first.
  final List<Widget> actions;

  /// What the box around all of that looks like, on top of
  /// [StyledThemeData.emptyState].
  final Style? style;

  /// What the title looks like, on top of [StyledThemeData.emptyStateTitle].
  final Style? titleStyle;

  @override
  Widget build(BuildContext context) => EmptyPlace(
    icon: icon,
    title: title,
    message: message,
    actions: actions,
    style: style,
    titleStyle: titleStyle,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title))
      ..add(StringProperty('message', message, defaultValue: null));
  }
}

/// An icon with some texts and buttons below it, in the middle of a place where
/// there is nothing else.
class EmptyPlace extends StatelessWidget {
  /// Creates the content of an empty place.
  const EmptyPlace({
    super.key,
    this.icon,
    this.title,
    this.message,
    this.actions = const [],
    this.states = const {},
    this.isNews = false,
    this.semanticLabel,
    this.style,
    this.titleStyle,
  });

  /// See the same names in a [StyledEmptyState].
  final Widget? icon;

  /// See the same names in a [StyledEmptyState].
  final String? title, message;

  /// See the same names in a [StyledEmptyState].
  final List<Widget> actions;

  /// What is special about it.
  final Set<WidgetState> states;

  /// Whether a screen reader reads the texts at once, because something has
  /// changed.
  final bool isNews;

  /// What it reads if there are no texts.
  final String? semanticLabel;

  /// See the same names in a [StyledEmptyState].
  final Style? style, titleStyle;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        maxWidth: 400,
        padding: const EdgeInsets.all(24),
        selfAlignment: Alignment.center,
        textAlign: TextAlign.center,
        motion: base.slowMotion,
      ),
      part: (theme) => theme.emptyState,
      own: style,
      states: states,
    );
    final inside = base.inside(look);
    final texts = ComeAndGo(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon case final icon?)
          Padding(
            key: const PartKey('icon'),
            padding: const EdgeInsets.only(bottom: 12),
            child: IconTheme.merge(
              data: IconThemeData(
                size: 32,
                color: inside.readable(inside.tint(0.6), contrast: 3),
              ),
              child: ChangingChild(given: icon),
            ),
          ),
        if (title case final title?)
          Part(
            key: const PartKey('title'),
            look: lookOf(
              context,
              base: inside,
              plain: Style(
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                motion: base.motion,
              ),
              kind: (theme) => theme.titles,
              part: (theme) => theme.emptyStateTitle,
              own: titleStyle,
              states: states,
            ),
            states: states,
            child: Semantics(
              header: true,
              headingLevel: usualHeadingLevel,
              child: ChangingText(title, alignment: Alignment.topCenter),
            ),
          ),
        if (message case final message?)
          Part(
            key: const PartKey('message'),
            look: lookOf(
              context,
              base: inside,
              plain: Style(
                padding: const EdgeInsets.only(top: 4),
                textStyle: TextStyle(color: inside.tint(0.7)),
                motion: base.motion,
              ),
              part: (theme) => null,
            ),
            child: ChangingText(message, alignment: Alignment.topCenter),
          ),
      ],
    );
    return Place(
      look: look,
      child: Part(
        look: lookInside(look).merge(const Style(padding: EdgeInsets.zero)),
        states: states,
        ground: inside.page,
        child: _Scrolling(
          // This scrolls along, so nothing is cut off before the edge.
          child: MovingBox(
            style: Style(padding: look.padding, motion: look.motion),
            child: ComeAndGo(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                KeyedSubtree(
                  key: const PartKey('texts'),
                  child: isNews
                      ? Semantics(
                          container: true,
                          liveRegion: true,
                          label: semanticLabel,
                          child: texts,
                        )
                      : texts,
                ),
                if (actions.isNotEmpty)
                  Padding(
                    key: const PartKey('actions'),
                    padding: const EdgeInsets.only(top: 16),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: actions,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Scrolls its child if there is too little space.
class _Scrolling extends SingleChildRenderObjectWidget {
  _Scrolling({required Widget child})
    : super(
        child: OwnPlaces(
          child: SingleChildScrollView(primary: false, child: child),
        ),
      );

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderScrolling();
}

/// Says that there is no line for the texts of others, so that all of it can
/// be measured. The scrollable of Flutter doesn't do that.
class _RenderScrolling extends RenderProxyBox {
  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;
}
