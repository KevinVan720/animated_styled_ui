import 'package:animated_styled_ui/src/follows.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/seen.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/work_painter.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// The states of everything that somebody confirms something with.
Set<WidgetState> confirmingStates(RawConfirmDetails details) => {
  ...details.states,
  ...switch (details.state) {
    RawWorkState.working || RawWorkState.done => const {WidgetState.selected},
    RawWorkState.failed => const {WidgetState.error},
    _ => const {},
  },
};

/// Everything that confirms something is like a button, but not as large. So it
/// only has the shape of one, and moves like it.
Style? likeButtons(StyledThemeData theme) => switch (theme.button) {
  final button? => Style(shape: button.shape, motion: button.motion),
  null => null,
};

/// What a theme fills a [button] with, and the border and the text on that. This
/// is for a part that isn't a button, but looks like one.
Style? paintOf(Style? button, {bool hasSide = true, bool hasText = true}) {
  if (button == null) return null;
  final side = switch (button) {
    _ when !hasSide => null,
    Style(:final side?) => side,
    Style(shape: OutlinedBorder(:final side)) when side != BorderSide.none =>
      side,
    _ => null,
  };
  return Style(
    color: button.color,
    gradient: button.gradient,
    painter: button.painter,
    side: side,
    textStyle: switch (button.textStyle?.color) {
      final color? when hasText => TextStyle(color: color),
      _ => null,
    },
  );
}

/// The style that a theme has for a [part] that is filled. If nobody can undo
/// what it does, then only its form counts, because it has the colors of a
/// destructive button.
PartOfTheme partFor(PartOfTheme part, {required bool isDestructive}) =>
    (theme) => switch (part(theme)) {
      final style? when isDestructive => withoutColors(
        style,
      ).merge(Style(painter: style.painter)),
      final style => style,
    };

/// Finds out what something looks like, whose text has the color of errors after
/// one, or always if it [isDestructive]. That color depends on what is behind it,
/// so it takes the [look] without it first.
Style withErrorText(
  BaseLook base,
  Set<WidgetState> states,
  Style Function(Style? own) look, {
  bool isDestructive = false,
  required Style? own,
}) {
  final usual = look(own);
  if (!isDestructive && !states.contains(WidgetState.error)) return usual;
  final red = base.destructiveTextOn(usual);
  return look(red.copyWith(error: red).merge(own));
}

/// How much higher a line of text is than usual on this device.
double extraHeightIn(BuildContext context) =>
    (MediaQuery.textScalerOf(context).scale(20) - 20).clamp(0, double.infinity);

/// A box of any shape that shows how something stands that somebody has
/// confirmed. First, there is an icon in it. While the work goes on, a part of a
/// line runs around it, and then there is a check mark.
class WorkBox extends StatelessWidget {
  /// Creates a box.
  const WorkBox({
    super.key,
    required this.state,
    required this.look,
    required this.states,
    this.lineWidth = 2.5,
    this.lineInset = 0,
    this.icon,
  });

  /// How it stands. If it has failed, somebody can try it again, so this looks
  /// like the start.
  final RawWorkState state;

  /// What the box looks like. This has to come from `lookOf`.
  final Style look;

  /// The states of the component.
  final Set<WidgetState> states;

  /// How wide the line is that runs around, and how far it is from the edges of
  /// the box.
  final double lineWidth, lineInset;

  /// What is in the box at the start.
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context), canMove = canSlide(context);
    final isWorking = state == RawWorkState.working;
    return StillUnlessSeen(
      isEndless: isWorking && canMove,
      child: RawWorkMark(
        state: state == RawWorkState.failed ? RawWorkState.waiting : state,
        motion: rawMotionOf(look.motion),
        builder: (context, details) {
          Widget sign(RawWorkState state, Widget icon) => AnimatedBuilder(
            animation: details.repaint,
            builder: (context, icon) {
              final share = details.shareOf(state);
              return Opacity(
                opacity: share.clamp(0, 1),
                child: Transform.scale(scale: canMove ? share : 1, child: icon),
              );
            },
            child: icon,
          );
          return Follows(
            places: details.repaint,
            child: Part(
              look: look.merge(
                Style(
                  painter: WorkPainter(
                    details,
                    box: look.painter ?? const StylePainter(),
                    line: DynamicBorderSide(
                      color: look.textStyle?.color ?? base.inside(look).ink,
                      width: lineWidth,
                      strokeCap: StrokeCap.round,
                    ),
                    inset: lineInset,
                  ),
                ),
              ),
              states: states,
              child: IconsLikeText(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (icon case final icon?) sign(RawWorkState.waiting, icon),
                    sign(RawWorkState.done, const StyledGlyph(RawGlyph.check)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// An icon beside a text, which turns into a line that runs around while some
/// work goes on, and then into a check mark.
///
/// It has the shape of a `StyledWorkMark`, but the size and the color of the
/// text.
class WorkSign extends StatelessWidget {
  /// Creates a sign for work in this [state].
  const WorkSign({
    super.key,
    required this.state,
    this.icon,
    this.canGrow = true,
  });

  /// How the work stands.
  final RawWorkState state;

  /// What is there before it starts.
  final Widget? icon;

  /// Whether it is larger with larger letters, see [IconsLikeText.canGrow].
  final bool canGrow;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final text = RestingTextStyle.of(context);
    final size = IconsLikeText.sizeFor(text.fontSize ?? 14);
    // It gets larger at once, just like the letters.
    final letters = canGrow
        ? MediaQuery.textScalerOf(context).scale(size) / size
        : 1.0;
    final Style(:shape) = lookOf(
      context,
      base: base,
      plain: const Style(shape: CircleBorder()),
      part: (theme) => theme.workMark,
    );
    return Align(
      widthFactor: letters,
      heightFactor: letters,
      child: Transform.scale(
        scale: letters,
        child: MediaQuery.withNoTextScaling(
          child: WorkBox(
            state: state,
            look: Style(
              width: size,
              height: size,
              shape: shape,
              textStyle: TextStyle(color: text.color),
              motion: base.slowMotion,
            ),
            states: const {},
            lineWidth: 2,
            icon: icon,
          ),
        ),
      ),
    );
  }
}

/// What a busy button has in the place of its icon.
class BusySign extends StatelessWidget {
  /// Creates the sign of a button that is busy.
  const BusySign({super.key, this.canGrow = true});

  /// Whether it is larger with larger letters, see [IconsLikeText.canGrow].
  final bool canGrow;

  // A screen reader hears it from the button.
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: WorkSign(state: RawWorkState.working, canGrow: canGrow),
  );
}

/// Lets a screen reader say that a button is busy now.
class SaysBusy extends StatefulWidget {
  /// Creates what is in a button.
  const SaysBusy({super.key, required this.isBusy, required this.child});

  /// Whether the button is busy.
  final bool isBusy;

  /// What is in it.
  final Widget child;

  /// How a screen reader says that.
  static String wordOf(BuildContext context) =>
      RawWidgetsLocalizations.of(context).workStateLabel(RawWorkState.working);

  @override
  State<SaysBusy> createState() => _SaysBusyState();
}

class _SaysBusyState extends State<SaysBusy> {
  @override
  void didUpdateWidget(SaysBusy oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isBusy || oldWidget.isBusy) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) announce(context, SaysBusy.wordOf(context));
    });
  }

  // On Android, it reads the whole button again as soon as this is live.
  @override
  Widget build(BuildContext context) =>
      Semantics(liveRegion: widget.isBusy ? true : null, child: widget.child);
}
