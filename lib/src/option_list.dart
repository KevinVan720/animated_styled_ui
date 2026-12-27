import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What the box around the options of a field looks like, which opens on this
/// [side] of it.
Style optionsLook(
  BuildContext context, {
  required RawPopoverSide? side,
  Style? own,
}) {
  final base = BaseLook.of(context);
  return lookOf(
    context,
    base: base,
    plain: plainSurface(base).merge(
      plainClosed(
        side,
        Directionality.of(context),
      ).merge(const Style(padding: EdgeInsets.all(4))),
    ),
    kind: (theme) => theme.popups,
    part: (theme) => theme.menu,
    own: own,
  );
}

/// One of the options in that box.
class OptionRow extends StatelessWidget {
  /// Creates the row of an option.
  const OptionRow({
    super.key,
    required this.states,
    this.leading,
    this.isMarked,
    this.style,
    required this.child,
  });

  /// The states of the option. The one that a key would take has the focus.
  final Set<WidgetState> states;

  /// What is at its start.
  final Widget? leading;

  /// Whether it has a check mark at its end, if somebody can choose several
  /// options. With null, there is no space for one.
  final bool? isMarked;

  /// What it looks like, on top of [StyledThemeData.menuItem].
  final Style? style;

  /// What it is called.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    return Part(
      look: lookOf(
        context,
        base: base,
        plain: plainItem(base),
        part: (theme) => theme.menuItem,
        own: style,
        states: states,
        answersTo: answersToAll,
      ),
      states: states,
      child: ItemRow(
        leading: leading,
        trailing: switch (isMarked) {
          final isMarked? => MovingBox(
            startsHidden: false,
            hidden: !isMarked,
            style: Style(
              motion: motionIn(context, base.motion),
              hidden: closedLookIn(
                context,
                const Style(opacity: 0, scale: 0.6),
              ),
            ),
            child: const StyledGlyph(RawGlyph.check),
          ),
          null => null,
        },
        child: child,
      ),
    );
  }
}

/// What the box says if there are no options in it.
class OptionsNote extends StatelessWidget {
  /// Creates a text in the place of an option.
  const OptionsNote(
    this.text, {
    super.key,
    this.isWrong = false,
    this.itemStyle,
    this.style,
  });

  /// The text.
  final String text;

  /// Whether it is an error. Otherwise, it is as pale as a hint.
  final bool isWrong;

  /// What an option looks like. The text is in the same place.
  final Style? itemStyle;

  /// What a hint, or an error, looks like. Only its letters are used.
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final states = {if (isWrong) WidgetState.error};
    final letters = lookOf(
      context,
      base: base,
      plain: isWrong
          ? Style(textStyle: TextStyle(color: base.errorText))
          : plainHint(base),
      part: (theme) => isWrong ? theme.fieldHelper : theme.fieldHint,
      own: style,
      states: states,
    ).textStyle;
    return Part(
      look: lookOf(
        context,
        base: base,
        plain: plainItem(base),
        formOf: (theme) => theme.menuItem,
        part: (_) => null,
        own: itemStyle == null ? null : withoutColors(itemStyle!),
        always: Style(textStyle: letters),
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        heightFactor: 1,
        child: Text(text),
      ),
    );
  }
}

/// What the box says if nobody could find any options, with a way to try that
/// again.
class OptionsError extends StatelessWidget {
  /// Creates the texts for an [error].
  const OptionsError(this.error, {super.key, this.itemStyle, this.noteStyle});

  /// What went wrong, and how to try again.
  final RawSearchError error;

  /// What an option looks like, and what an error looks like.
  final Style? itemStyle, noteStyle;

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    return SingleChildScrollView(
      primary: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The list around this already tells it to a screen reader.
          ExcludeSemantics(
            child: OptionsNote(
              words.searchFailedMessage,
              isWrong: true,
              itemStyle: itemStyle,
              style: noteStyle,
            ),
          ),
          RawButton(
            onPressed: error.retry,
            builder: (context, states, _) => OptionRow(
              states: {...states, if (error.focused) WidgetState.focused},
              style: itemStyle,
              child: Text(words.retryButtonLabel),
            ),
          ),
        ],
      ),
    );
  }
}
