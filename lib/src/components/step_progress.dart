import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/press_once.dart';
import 'package:animated_styled_ui/src/steady_button.dart';
import 'package:animated_styled_ui/src/steps_layout.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A step of a [StyledStepProgress].
@immutable
class StyledStep with Diagnosticable {
  /// Creates a step.
  const StyledStep({required this.label});

  /// Its name, which is also what a screen reader says.
  final String label;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(StringProperty('label', label));
  }
}

/// The steps of something that takes some time, such as an order, and how far
/// somebody is.
///
/// ```dart
/// StyledStepProgress(
///   steps: const [
///     StyledStep(label: 'Cart'),
///     StyledStep(label: 'Address'),
///     StyledStep(label: 'Payment'),
///   ],
///   currentStep: step,
///   onStepPressed: (step) => setState(() => this.step = step),
/// )
/// ```
///
/// In a row, it is as wide as it can be. If there is too little space for all
/// labels, only that of the current step is there.
class StyledStepProgress extends StatefulWidget {
  /// Creates the steps.
  const StyledStepProgress({
    super.key,
    required this.steps,
    required this.currentStep,
    this.onStepPressed,
    this.direction = Axis.horizontal,
    this.markStyle,
    this.labelStyle,
    this.lineStyle,
    this.semanticLabel,
  }) : assert(currentStep >= 0, 'The first step is 0.');

  /// All steps, from the first to the last one.
  final List<StyledStep> steps;

  /// The step that somebody is at. The first one is 0. If all of them are done,
  /// this is the number of [steps].
  final int currentStep;

  /// Called with a step that is done if somebody wants to go back to it.
  /// Without this, nobody can tap the steps.
  final ValueChanged<int>? onStepPressed;

  /// Whether the steps are beside or below each other.
  final Axis direction;

  /// What the mark of each step looks like, on top of
  /// [StyledThemeData.stepMark].
  ///
  /// If the step is done, it is in the state [WidgetState.selected]. The mark
  /// of the current step is in the state [WidgetState.focused].
  final Style? markStyle;

  /// What the label of each step looks like, on top of
  /// [StyledThemeData.stepLabel]. It is in the same states as the mark.
  final Style? labelStyle;

  /// What a line between two marks looks like, on top of
  /// [StyledThemeData.stepLine].
  ///
  /// When the step before it is done, it gets filled with its look in the state
  /// [WidgetState.selected].
  final Style? lineStyle;

  /// What a screen reader calls all of it, for example "Your order".
  final String? semanticLabel;

  @override
  State<StyledStepProgress> createState() => _StyledStepProgressState();
}

class _StyledStepProgressState extends State<StyledStepProgress> {
  /// What a finger, a mouse and the keyboard do with each step.
  var _touches = <WidgetStatesController>[];

  @override
  void initState() {
    super.initState();
    _updateTouches();
  }

  @override
  void didUpdateWidget(StyledStepProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateTouches();
  }

  void _updateTouches() {
    final count = widget.steps.length;
    for (final touches in _touches.skip(count)) {
      touches.dispose();
    }
    _touches = [
      ..._touches.take(count),
      for (var step = _touches.length; step < count; step++)
        WidgetStatesController(),
    ];
  }

  @override
  void dispose() {
    for (final touches in _touches) {
      touches.dispose();
    }
    super.dispose();
  }

  bool get _isRow => widget.direction == Axis.horizontal;

  @override
  Widget build(BuildContext context) {
    final StyledStepProgress(:steps, :currentStep) = widget;
    if (steps.isEmpty) return const SizedBox.shrink();
    final base = BaseLook.of(context);
    final line = _line(base, const {});
    final fill = _line(base, const {WidgetState.selected});
    final last = steps.length - 1;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: Gliding(
        places: [
          for (var step = 0; step < last; step++) step < currentStep ? 1 : 0,
        ],
        motion: fill.motion,
        builder: (context, filled) => StepsLayout(
          direction: widget.direction,
          target: widget.onStepPressed == null ? 0 : base.target,
          filled: filled,
          lines: [for (var step = 0; step < last; step++) Part(look: line)],
          fills: [for (var step = 0; step < last; step++) Part(look: fill)],
          marks: [
            for (var step = 0; step <= last; step++) _part(base, step, _mark),
          ],
          labels: [
            for (var step = 0; step <= last; step++) _part(base, step, _label),
          ],
          areas: [for (var step = 0; step <= last; step++) _area(step)],
        ),
      ),
    );
  }

  Style _line(BaseLook base, Set<WidgetState> states) => lookInside(
    lookOf(
      context,
      base: base,
      plain: Style(
        width: _isRow ? null : 2,
        height: _isRow ? 2 : null,
        color: base.tint(0.2),
        shape: const StadiumBorder(),
        motion: base.slowMotion,
        selected: Style(color: base.accentLine),
      ),
      part: (theme) => theme.stepLine,
      own: widget.lineStyle,
      states: states,
    ),
  );

  /// A part of a [step] that shows what somebody does with all of it.
  Widget _part(
    BaseLook base,
    int step,
    Widget Function(BaseLook base, int step, Set<WidgetState> states) build,
  ) => ExcludeSemantics(
    child: ListenableBuilder(
      listenable: _touches[step],
      builder: (context, _) => build(base, step, {
        if (step < widget.currentStep) WidgetState.selected,
        if (step == widget.currentStep) WidgetState.focused,
        ..._touches[step].value.intersection(answersToAll),
      }),
    ),
  );

  Widget _mark(BaseLook base, int step, Set<WidgetState> states) {
    final isDone = step < widget.currentStep;
    final line = base.on(const Style(), base.tint(0.3), contrast: 3);
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        width: 28,
        height: 28,
        padding: const EdgeInsets.all(4),
        color: base.tint(0),
        shape: const CircleBorder(),
        side: BorderSide(color: isDone ? base.accent : line, width: 1.5),
        textStyle: TextStyle(
          color: base.tint(0.7),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        motion: base.slowMotion,
        focused: Style(
          side: BorderSide(color: base.accentLine, width: 2),
          textStyle: TextStyle(color: base.accentText),
        ),
        selected: Style(
          color: base.accent,
          textStyle: TextStyle(color: base.onAccent),
          focused: base.focusRing,
        ),
      ),
      part: (theme) => theme.stepMark,
      own: widget.markStyle,
      states: states,
      answersTo: answersToPress,
      // The step that somebody has just gone back to can still have the focus.
      always: !isDone && _touches[step].value.contains(WidgetState.focused)
          ? base.focusRing
          : null,
    );
    Widget only(bool isThere, Widget child) => MovingBox(
      style: Style(
        motion: motionIn(context, base.popMotion),
        hidden: closedLookIn(context, const Style(scale: 0.4, opacity: 0)),
      ),
      hidden: !isThere,
      startsHidden: false,
      child: FittedBox(fit: BoxFit.scaleDown, child: child),
    );
    return Part(
      look: lookInside(look),
      states: states,
      child: Stack(
        alignment: Alignment.center,
        children: [
          only(
            !isDone,
            Text(RawWidgetsLocalizations.of(context).formatDecimal(step + 1)),
          ),
          only(isDone, const StyledGlyph(RawGlyph.check, size: 16)),
        ],
      ),
    );
  }

  Widget _label(BaseLook base, int step, Set<WidgetState> states) {
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        textStyle: TextStyle(
          color: base.tint(0.7),
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        motion: base.slowMotion,
        focused: Style(textStyle: TextStyle(color: base.ink)),
      ),
      part: (theme) => theme.stepLabel,
      own: widget.labelStyle,
      states: states,
    );
    return Part(
      look: lookInside(look),
      states: states,
      child: Text(
        widget.steps[step].label,
        textAlign: _isRow ? TextAlign.center : null,
      ),
    );
  }

  /// What somebody can tap and a screen reader finds, around all of a [step].
  Widget _area(int step) {
    final StyledStepProgress(:steps, :currentStep, :onStepPressed) = widget;
    final words = RawWidgetsLocalizations.of(context);
    final label = steps[step].label, isDone = step < currentStep;
    final position = words.positionLabel(step + 1, steps.length);
    final value = isDone
        ? '$position${words.listSeparator}${words.doneButtonLabel}'
        : position;
    return PressOnce(
      child: SteadyButton(
        onPressed: isDone && onStepPressed != null
            ? () => onStepPressed(step)
            : null,
        label: label,
        value: value,
        isCurrent: step == currentStep,
        statesController: _touches[step],
        builder: (context, states) => const SizedBox.expand(),
      ),
    );
  }
}
