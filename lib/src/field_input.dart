import 'package:animated_styled_ui/src/add_ons.dart';
import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/mentions_around.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/suggesting.dart';
import 'package:animated_styled_ui/src/text_menu.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What somebody types in a field: the text, its hint, and the short texts
/// beside it.
///
/// It has no box of its own. The [builder] puts it into one, such as a
/// `FieldBox`. The label is around all of that, in a `StyledField`:
///
/// ```dart
/// StyledField(
///   labelText: 'City',
///   focusNode: focusNode,
///   child: FieldInput(
///     look: look,
///     states: states,
///     statesController: statesController,
///     controller: controller,
///     focusNode: focusNode,
///     builder: (input) => FieldBox(look: look, states: states, child: input),
///   ),
/// )
/// ```
///
/// A [FieldInputState] has everything that this needs.
class FieldInput extends StatelessWidget {
  /// Creates the text in a field.
  const FieldInput({
    super.key,
    required this.look,
    required this.states,
    required this.statesController,
    required this.controller,
    required this.focusNode,
    this.hintText,
    this.suggestion,
    this.prefixText,
    this.suffixText,
    this.hintStyle,
    this.addOnStyle,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.autofocus = false,
    this.autocorrect,
    this.enableSuggestions = true,
    this.minLines,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints = const [],
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.onEditingComplete,
    this.onTap,
    this.onTapOutside,
    required this.builder,
  });

  /// The look of the box, from `lookOf`. The text is part of it.
  final Style look;

  /// The states of the field.
  final Set<WidgetState> states;

  /// Finds out what a finger, a mouse or a key does in the field.
  final WidgetStatesController statesController;

  /// Has the text.
  final TextEditingController controller;

  /// The focus of the field.
  final FocusNode focusNode;

  /// The other texts, as in a `StyledTextField`.
  final String? hintText, suggestion, prefixText, suffixText;

  /// What they look like.
  final Style? hintStyle, addOnStyle;

  /// How the text can be used, as in a `StyledTextField`.
  final bool enabled, readOnly, obscureText, autofocus;

  /// How a phone helps to write it.
  final bool? autocorrect;

  /// Whether a phone suggests words.
  final bool enableSuggestions;

  /// How long the text can be, as in a `StyledTextField`.
  final int? minLines, maxLines, maxLength;

  /// Which keyboard a phone shows.
  final TextInputType? keyboardType;

  /// Which key it has in place of the enter key.
  final TextInputAction? textInputAction;

  /// Which letters it makes large.
  final TextCapitalization textCapitalization;

  /// What the device can fill in here.
  final Iterable<String> autofillHints;

  /// What changes the text while somebody types.
  final List<TextInputFormatter>? inputFormatters;

  /// Called with the text, as in a `StyledTextField`.
  final ValueChanged<String>? onChanged, onSubmitted;

  /// Called for the enter key and for a tap, as in a `StyledTextField`.
  final VoidCallback? onEditingComplete, onTap;

  /// Called for a tap beside the field while it has the focus.
  final TapRegionCallback? onTapOutside;

  /// Puts the text into its box. A tap on anything in there goes to the text.
  final Widget Function(Widget input) builder;

  @override
  Widget build(BuildContext context) {
    // The tab key would never leave the field if it could only take a part of
    // the words.
    final canTake = switch ((suggestion?.characters.length, maxLength)) {
      (final length?, final most?) when most > 0 => length <= most,
      _ => true,
    };
    final base = BaseLook.of(context), inBox = base.inside(look);
    MentionsAround.tell(context, controller, inBox);
    // In a password or a command, an iPhone also can't turn "--" into a long
    // dash.
    final isLiteral = autocorrect == false;
    final hintLook = lookOf(
      context,
      base: inBox,
      plain: plainHint(inBox).merge(const Style(hidden: Style(opacity: 0))),
      part: (theme) => theme.fieldHint,
      own: hintStyle,
      states: states,
    );
    // The text doesn't take its style from the box that it is in, so this is
    // around it.
    return LazyContainer(
      style: Style(textStyle: look.textStyle, motion: look.motion),
      child: OwnPlaces(
        child: Suggesting(
          look: hintLook,
          focusNode: focusNode,
          isOneLine: maxLines == 1,
          builder: (words) => RawTextField(
            controller: controller,
            focusNode: focusNode,
            statesController: statesController,
            hintText: hintText,
            enabled: enabled,
            readOnly: readOnly,
            obscureText: obscureText,
            autofocus: autofocus,
            minLines: minLines,
            maxLines: maxLines,
            maxLength: maxLength,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            textCapitalization: textCapitalization,
            autocorrect: autocorrect,
            smartDashesType: isLiteral ? SmartDashesType.disabled : null,
            smartQuotesType: isLiteral ? SmartQuotesType.disabled : null,
            enableSuggestions: enableSuggestions,
            autofillHints: autofillHints,
            inputFormatters: inputFormatters,
            onChanged: onChanged,
            onEditingComplete: onEditingComplete,
            onSubmitted: onSubmitted,
            onTap: onTap,
            onTapOutside: onTapOutside,
            suggestion: canTake ? suggestion : null,
            suggestionStyle: words.style,
            suggestionButtonBuilder: words.buildKey,
            contextMenuBuilder: TextMenu.on(context),
            textAlign: look.textAlign ?? TextAlign.start,
            cursorColor: inBox.accentLine,
            cursorErrorColor: base.error,
            selectionColor: inBox.accentLine.withValues(alpha: 0.3),
            builder: (context, field) {
              words.show(field.suggested);
              return builder(
                AddOns(
                  prefix: _TextBeside(
                    prefixText,
                    look: _addOnLook(context, inBox, isFirst: true),
                    states: states,
                  ),
                  suffix: _TextBeside(
                    suffixText,
                    look: _addOnLook(context, inBox, isFirst: false),
                    states: states,
                  ),
                  child: RawTextFieldHint(
                    field: field,
                    hint: _TextBeside(
                      hintText,
                      look: hintLook,
                      states: states,
                      isHint: true,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Style _addOnLook(
    BuildContext context,
    BaseLook inBox, {
    required bool isFirst,
  }) => lookOf(
    context,
    base: inBox,
    plain: plainHint(inBox).merge(
      Style(
        padding: isFirst
            ? const EdgeInsetsDirectional.only(end: 6)
            : const EdgeInsetsDirectional.only(start: 6),
        clipBehavior: Clip.hardEdge,
        hidden: const Style(width: 0, opacity: 0),
      ),
    ),
    part: (theme) => theme.fieldAddOn,
    own: addOnStyle,
    states: states,
  );
}

/// A short text beside what somebody types, or a hint in its place. It closes
/// if it goes away.
class _TextBeside extends StatefulWidget {
  const _TextBeside(
    this.text, {
    required this.look,
    required this.states,
    this.isHint = false,
  });

  final String? text;
  final Style look;
  final Set<WidgetState> states;

  /// Whether it can have as many lines as the field, and only fades.
  final bool isHint;

  @override
  State<_TextBeside> createState() => _TextBesideState();
}

class _TextBesideState extends State<_TextBeside> {
  /// The text, or the one that was there before it closed.
  String? _text;

  @override
  Widget build(BuildContext context) {
    final _TextBeside(:text, :look, :states, :isHint) = widget;
    _text = text ?? _text;
    return LazyContainer(
      states: states,
      startsHidden: false,
      hidden: text == null,
      onEnd: text == null ? () => setState(() => _text = null) : null,
      style: isHint
          ? look
          : look.merge(Style(motion: slideIn(context, look.motion))),
      // In an [IntrinsicWidth], Flutter 3.47 can't do without any text there.
      empty: isHint ? const Text('') : null,
      child: switch (_text) {
        final text? when isHint => Text(text),
        final text? => Text(
          text,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
        ),
        null => null,
      },
    );
  }
}

/// Has what a [FieldInput] needs: its text, its focus and its states. So
/// nobody has to give a field a controller or a focus node.
mixin FieldInputState<W extends StatefulWidget> on State<W> {
  /// The controller that somebody has given to this [field], or null.
  TextEditingController? controllerOf(W field);

  /// The focus node that somebody has given to this [field], or null.
  FocusNode? focusNodeOf(W field);

  /// The text at the start, if there is no controller.
  String get firstText => '';

  TextEditingController? _ownController;

  /// Has the text.
  TextEditingController get controller =>
      controllerOf(widget) ??
      (_ownController ??= TextEditingController(text: firstText));

  FocusNode? _ownNode;

  /// The focus of the field.
  FocusNode get focusNode =>
      focusNodeOf(widget) ??
      (_ownNode ??= FocusNode(debugLabel: '${widget.runtimeType}'));

  /// Finds out what a finger, a mouse or a key does in the field.
  late final statesController = WidgetStatesController()
    ..addListener(_onStates);

  void _onStates() {
    // What changes while this is built is known already.
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase != SchedulerPhase.persistentCallbacks) setState(() {});
  }

  /// The states of the field.
  Set<WidgetState> statesOf({required bool isEnabled, required bool isWrong}) =>
      {
        if (!isEnabled)
          WidgetState.disabled
        else
          for (final state in [WidgetState.hovered, WidgetState.focused])
            if (statesController.value.contains(state)) state,
        if (isWrong) WidgetState.error,
      };

  @override
  void didUpdateWidget(W oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = controllerOf(oldWidget), now = controllerOf(widget);
    if (before != null && now == null) {
      _ownController = TextEditingController.fromValue(before.value);
    } else if (before == null && now != null) {
      _ownController?.dispose();
      _ownController = null;
    }
    if (focusNodeOf(oldWidget) == null && focusNodeOf(widget) != null) {
      _ownNode?.dispose();
      _ownNode = null;
    }
  }

  @override
  void dispose() {
    _ownController?.dispose();
    _ownNode?.dispose();
    statesController.dispose();
    super.dispose();
  }
}
