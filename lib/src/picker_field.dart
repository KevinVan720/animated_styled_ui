import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/components/menu_button.dart';
import 'package:animated_styled_ui/src/date_typing.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/flowing.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What all fields for a date or a time have in common: somebody types it part
/// by part, or opens something to choose it there.
abstract class PickerField extends StatefulWidget {
  /// Creates a field.
  const PickerField({
    super.key,
    this.labelText,
    this.helperText,
    this.errorText,
    this.required = false,
    this.style,
    this.segmentStyle,
    this.hintStyle,
    this.labelStyle,
    this.helperStyle,
    this.buttonStyle,
    this.popoverStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// What the field is about. It is above the field.
  final String? labelText;

  /// What helps to fill it in. It is below the field.
  final String? helperText;

  /// What is wrong. Then this replaces the [helperText].
  final String? errorText;

  /// Whether it has to be filled in. Then the label has an asterisk, and a
  /// screen reader says it.
  final bool required;

  /// What the box of the field looks like, on top of
  /// [StyledThemeData.textField]. While the popover is open, it is in the
  /// state [WidgetState.focused].
  final Style? style;

  /// What each part looks like that somebody can type, such as the month, on
  /// top of [StyledThemeData.dateSegment]. The one that has the focus is in
  /// the state [WidgetState.focused].
  final Style? segmentStyle;

  /// What the texts look like that show what is missing, and those between the
  /// parts, on top of [StyledThemeData.fieldHint].
  final Style? hintStyle;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper]. An error is in the state
  /// [WidgetState.error].
  final Style? helperStyle;

  /// What the button at the end of the field looks like, on top of
  /// [StyledThemeData.innerButton].
  final Style? buttonStyle;

  /// What the box looks like that the button opens, on top of
  /// [StyledThemeData.popover]. Its [Style.hidden] says how it opens.
  final Style? popoverStyle;

  /// What a screen reader calls the field, if there is no [labelText].
  final String? semanticLabel;

  /// Lets you give the field the focus. It goes to the first part that is
  /// still empty.
  final FocusNode? focusNode;

  /// Whether the field has the focus at the start.
  final bool autofocus;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('labelText', labelText, defaultValue: null))
      ..add(StringProperty('helperText', helperText, defaultValue: null))
      ..add(StringProperty('errorText', errorText, defaultValue: null));
  }
}

/// The space around everything in what the button of a [PickerField] opens.
const popupPadding = EdgeInsets.all(12);

/// The state of a [PickerField] for a [V].
abstract class PickerFieldState<W extends PickerField, V extends Object>
    extends State<W>
    with AutomaticKeepAliveClientMixin<W> {
  /// What the app says.
  V? get value;

  /// What the app wants to hear. Without it, nobody can change anything.
  ValueChanged<V?>? get onChanged;

  /// The icon of the button.
  RawGlyph get glyph;

  /// How wide the field is where nothing limits it.
  double get usualWidth => Place.fieldWidth;

  /// What the button does.
  String buttonLabel(RawWidgetsLocalizations words);

  /// What is wrong with what somebody has typed, or null.
  String? problem(RawWidgetsLocalizations words) => null;

  /// Builds what somebody types. It says that with [type].
  Widget buildParts(BuildContext context, PartBuilders builders);

  /// Forgets what somebody has typed.
  void forget() {}

  /// Builds what the button opens. What somebody takes there goes to [choose].
  Widget buildPopup(BuildContext context, RawPopoverInfo popup);

  /// Whether all of that scrolls if there is too little space for it. If not,
  /// it does that itself.
  bool get popupScrolls => true;

  /// Whether somebody can change the value.
  bool get isEnabled => onChanged != null;

  /// What a screen reader calls the field.
  String? get label => widget.labelText ?? widget.semanticLabel;

  /// Whether the first part has the focus at the start.
  bool get autofocus => widget.autofocus && _round == 0;

  /// What the app has heard last, since the field has the focus.
  (V?,)? _told;

  /// How often the field has started again with what the app says.
  int _round = 0;

  /// Tells the app what somebody has typed.
  void type(V? value) {
    _told = (value,);
    onChanged?.call(value);
  }

  /// Closes the [popup], and tells the app what somebody has chosen there.
  void choose(RawPopoverInfo popup, V value) {
    popup.close();
    onChanged?.call(value);
  }

  /// Closes the keyboard of a phone, which has a key for that.
  void onEditingComplete() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android || TargetPlatform.iOS:
        FocusManager.instance.primaryFocus?.unfocus();
      case _:
    }
  }

  FocusNode? _ownNode;
  FocusNode get _node =>
      widget.focusNode ?? (_ownNode ??= FocusNode(debugLabel: '$W'));
  final _buttonNode = FocusNode(debugLabel: 'The button of a field');
  late final _typing = DateTyping(() => _node);
  bool _isHovered = false, _isTyping = false;

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(W oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode == oldWidget.focusNode) return;
    (oldWidget.focusNode ?? _ownNode)?.removeListener(_onFocus);
    if (widget.focusNode != null) {
      _ownNode?.dispose();
      _ownNode = null;
    }
    _node.addListener(_onFocus);
  }

  @override
  void dispose() {
    _typing.stop();
    _node.removeListener(_onFocus);
    _ownNode?.dispose();
    _buttonNode.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_node.hasPrimaryFocus) {
      // The field can't do anything with the focus, but its parts can.
      final parts = _node.traversalDescendants;
      (parts.where((part) => !DateTyping.isFilledIn(part)).firstOrNull ??
              parts.firstOrNull)
          ?.requestFocus();
    }
    if (_node.hasFocus == _isTyping) return;
    setState(() => _isTyping = _node.hasFocus);
    updateKeepAlive();
    if (_isTyping) return _typing.start();
    _typing.stop();
    // If the app didn't take what somebody has typed, it goes away now.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isTyping) return;
      if (_told case (final told,) when told != value) {
        setState(() {
          _round++;
          forget();
        });
      }
      _told = null;
    });
  }

  /// Whether a list keeps the field while nobody can see it. Like a text field,
  /// it still has what somebody types if they scroll to look something up.
  @override
  bool get wantKeepAlive => _isTyping;

  void _onTap() {
    if (!_node.hasFocus) _node.requestFocus();
  }

  static const _placement = RawPopoverPlacement(
    gap: 6,
    fit: RawPopoverFit.whole,
    matchAnchorWidth: false,
  );

  /// Whether it has opened above the field. It stays on its side while it is
  /// open, so it doesn't jump if it gets larger.
  bool? _isAbove;

  /// Below the field, or above it. If there is too little space on both sides,
  /// it is in front of the field, so that nobody has to scroll in it.
  Offset _placeOf(RawPopoverPositionContext popup) {
    final RawPopoverPositionContext(
      :bounds,
      anchorRect: field,
      surfaceSize: Size(:width, :height),
    ) = popup;
    final below = field.bottom + _placement.gap;
    final above = field.top - _placement.gap - height;
    final isAbove = _isAbove ??=
        below + height > bounds.bottom && above >= bounds.top;
    return Offset(
      max(
        bounds.left,
        min(
          popup.textDirection == TextDirection.ltr
              ? field.left
              : field.right - width,
          bounds.right - width,
        ),
      ),
      max(bounds.top, min(isAbove ? above : below, bounds.bottom - height)),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    Style lookIn(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: plainField(base, isWrong: states.contains(WidgetState.error)),
      kind: (theme) => theme.fields,
      part: (theme) => theme.textField,
      own: widget.style,
      states: states,
    );
    return Place(
      look: lookIn({if (!isEnabled) WidgetState.disabled}),
      usualWidth: usualWidth,
      child: StyledField(
        labelText: widget.labelText,
        semanticLabel: widget.semanticLabel,
        helperText: widget.helperText,
        errorText: widget.errorText ?? problem(words),
        required: widget.required,
        enabled: isEnabled,
        focusNode: _node,
        labelStyle: widget.labelStyle,
        helperStyle: widget.helperStyle,
        child: PopupButton(
          morphs: false,
          isMenu: false,
          placement: _placement,
          positionDelegate: _placeOf,
          kind: ButtonKind.plain,
          style: null,
          semanticLabel: label ?? buttonLabel(words),
          focusNode: null,
          isEnabled: isEnabled,
          isScrollable: popupScrolls,
          plainPopup: const Style(padding: popupPadding),
          popupPart: (theme) => theme.popover,
          popupStyle: widget.popoverStyle,
          popupBuilder: buildPopup,
          buttonBuilder: (context, toggle, isOpen) {
            final states = {
              if (!isEnabled) WidgetState.disabled,
              if (_isHovered && isEnabled) WidgetState.hovered,
              if (_isTyping || isOpen) WidgetState.focused,
              if (RawInputDecorator.isErrorOf(context)) WidgetState.error,
            };
            return _box(context, lookIn(states), states, toggle, isOpen);
          },
          child: null,
        ),
      ),
    );
  }

  Widget _box(
    BuildContext context,
    Style look,
    Set<WidgetState> states,
    VoidCallback? toggle,
    bool isOpen,
  ) {
    final base = BaseLook.of(context).inside(look);
    final space = _SegmentSpace.of(
      context,
      _Segment.lookIn(context, base, widget.segmentStyle, const {}),
      lettersOf(context).merge(look.textStyle),
    );
    final EdgeInsets(:left, :top, :right, :bottom) = paddingOf(context, look);
    final isMirrored = Directionality.of(context) == TextDirection.rtl;
    final open = toggle == null
        ? null
        : () {
            // The focus comes back to the button then, and not to one of the
            // parts, which would open the keyboard of a phone.
            _buttonNode.requestFocus();
            FocusManager.instance.applyFocusChangesIfNeeded();
            if (!isOpen) _isAbove = null;
            toggle();
          };
    final box = FieldBox(
      // The parts have space around them already, so that a finger hits them.
      look: look.merge(
        Style(
          padding: EdgeInsetsDirectional.only(
            start: max(0, (isMirrored ? right : left) - space.before),
            end: isMirrored ? left : right,
          ),
        ),
      ),
      states: states,
      trailing: InnerButtons([
        InnerButton(
          canGrow: true,
          icon: StyledGlyph(glyph),
          semanticLabel: buttonLabel(RawWidgetsLocalizations.of(context)),
          focusNode: _buttonNode,
          isOpen: isOpen,
          // All of a disabled field is pale already.
          style: const Style(disabled: Style(opacity: 1))
              .merge(widget.buttonStyle),
          onPressed: open,
        ),
      ]),
      child: Focus(
        focusNode: _node,
        canRequestFocus: isEnabled,
        skipTraversal: true,
        includeSemantics: false,
        child: Builder(
          key: PartKey(_round),
          builder: (context) => buildParts(context, (
            segment: (context, details) => WatchedPart(
              details: details,
              typing: _typing,
              child: _Segment(
                details,
                style: widget.segmentStyle,
                hintStyle: widget.hintStyle,
                space: EdgeInsets.fromLTRB(
                  space.beside,
                  max(0, top - space.above),
                  space.beside,
                  max(0, bottom - space.above),
                ),
              ),
            ),
            literal: (context, text) =>
                _Between(text, overlap: space.beside, style: widget.hintStyle),
            // In the [Wrap] of ui_core, a part would jump to the next line.
            frame: (context, _, parts) => parts is Wrap
                ? Flowing(motion: base.motion, children: parts.children)
                : parts,
          )),
        ),
      ),
    );
    return MouseRegion(
      cursor: isEnabled ? SystemMouseCursors.text : MouseCursor.defer,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // A screen reader goes to the parts themselves.
        excludeFromSemantics: true,
        onTap: isEnabled ? _onTap : null,
        child: CallbackShortcuts(
          bindings: {
            // The same key opens a list, and the calendar of a browser.
            if (!isOpen)
              const SingleActivator(LogicalKeyboardKey.arrowDown, alt: true):
                  ?open,
          },
          child: box,
        ),
      ),
    );
  }
}

/// How much space there is around each part.
class _SegmentSpace {
  const _SegmentSpace(this.beside, this.before, this.above);

  /// Finds out what parts with this [look] need, so that a finger hits them.
  ///
  /// All of them have the same space beside them, whether they are wide or not.
  /// So they still look like one text.
  factory _SegmentSpace.of(BuildContext context, Style look, TextStyle text) {
    final EdgeInsets(:left, :right, :top) = paddingOf(context, look);
    final fontSize = look.textStyle?.fontSize ?? text.fontSize ?? 14;
    // About as wide as two digits.
    final digits = MediaQuery.textScalerOf(context).scale(fontSize) * 1.15;
    final target = RawTapTargets.of(context).sizeOn().width;
    final beside = max(2.0, (target - digits - left - right) / 2);
    return _SegmentSpace(beside, beside + left, top);
  }

  /// The space beside its look.
  final double beside;

  /// The space before its text, together with that of its look.
  final double before;

  /// The space above its text in its look.
  final double above;
}

/// A part of a date or of a time that somebody can type.
class _Segment extends StatelessWidget {
  const _Segment(
    this.details, {
    required this.style,
    required this.hintStyle,
    required this.space,
  });

  final RawDateSegmentDetails details;
  final Style? style, hintStyle;

  /// What is around its look, but still belongs to it for a finger.
  final EdgeInsets space;

  static Style lookIn(
    BuildContext context,
    BaseLook base,
    Style? style,
    Set<WidgetState> states,
  ) => lookOf(
    context,
    base: base,
    plain: Style(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      color: base.accentLine.withValues(alpha: 0),
      shape: base.corners(0.5),
      // All digits are equally wide, so nothing moves while one changes.
      textStyle: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      motion: base.motion,
      focused: Style(
        color: base.accentLine,
        textStyle: TextStyle(color: base.onAccent),
      ),
    ),
    part: (theme) => theme.dateSegment,
    own: style,
    states: states,
  );

  /// What there is to see. As in every other field for a date, a day has at
  /// least two digits, so nothing moves if a 9 turns into a 10.
  String _textIn(BuildContext context) => switch (details) {
    RawDateSegmentDetails(isPlaceholder: true, :final text) ||
    RawDateSegmentDetails(
      type: RawDateSegmentType.year || RawDateSegmentType.dayPeriod,
      :final text,
    ) => text,
    RawDateSegmentDetails(:final text) => text.padLeft(
      2,
      RawWidgetsLocalizations.of(context).formatDecimal(0),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final RawDateSegmentDetails(:states, :isPlaceholder) = details;
    final base = BaseLook.of(context);
    final look = lookIn(context, base, style, states);
    final text = _textIn(context);
    return RawTapTargetPadding(
      child: MovingBox(
        states: states,
        style: Style(padding: space, motion: look.motion),
        child: Part(
          look: lookInside(look),
          states: states,
          ground: base.inside(look).page,
          child: Changing(
            value: isPlaceholder,
            motion: look.motion,
            child: isPlaceholder ? _Hint(text, style: hintStyle) : Text(text),
          ),
        ),
      ),
    );
  }
}

/// A text that nobody has typed.
class _Hint extends StatelessWidget {
  const _Hint(this.text, {required this.style});

  final String text;
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    return Part(
      look: lookOf(
        context,
        base: base,
        plain: plainHint(base),
        part: (theme) => theme.fieldHint,
        own: style,
      ),
      child: Text(text),
    );
  }
}

/// Something narrow between two parts. It can take some of the space that they
/// have beside them, so they aren't farther apart because of it.
class _Between extends SingleChildRenderObjectWidget {
  _Between(String text, {required this.overlap, required Style? style})
    : isAfter = !_inTheMiddle.hasMatch(text),
      super(child: _Hint(text, style: style));

  /// What is just as far away from both parts, such as a slash.
  static final _inTheMiddle = RegExp(r'^[\s\u200e\u200f/:–-]*$');

  /// How much of that space it can take.
  final double overlap;

  /// Whether it belongs to the part before it, such as a dot. In a date, that
  /// is on its left in all languages.
  final bool isAfter;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBetween(overlap, isAfter);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderBetween)
      ..overlap = overlap
      ..isAfter = isAfter;
  }
}

class _RenderBetween extends RenderShiftedBox {
  _RenderBetween(this._overlap, this._isAfter) : super(null);

  double _overlap;
  set overlap(double value) {
    if (value == _overlap) return;
    _overlap = value;
    markNeedsLayout();
  }

  bool _isAfter;
  set isAfter(bool value) {
    if (value == _isAfter) return;
    _isAfter = value;
    markNeedsLayout();
  }

  double _less(double width) => max(0, width - _overlap * (_isAfter ? 1 : 2));

  Size _around(Size size, BoxConstraints constraints) =>
      constraints.constrain(Size(_less(size.width), size.height));

  @override
  double computeMinIntrinsicWidth(double height) =>
      _less(super.computeMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _less(super.computeMaxIntrinsicWidth(height));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _around(child!.getDryLayout(constraints.loosen()), constraints);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child!.getDryBaseline(constraints.loosen(), baseline);

  @override
  void performLayout() {
    final child = this.child!
      ..layout(constraints.loosen(), parentUsesSize: true);
    size = _around(child.size, constraints);
    (child.parentData! as BoxParentData).offset = Offset(
      _isAfter ? -_overlap : (size.width - child.size.width) / 2,
      0,
    );
  }
}
