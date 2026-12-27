import 'package:animated_styled_ui/src/changing_parts.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/corners.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One message of a conversation.
///
/// ```dart
/// StyledMessageBubble(
///   text: 'See you at six',
///   outgoing: true,
///   time: message.sentAt,
///   status: RawChatStatus.read,
/// )
/// ```
///
/// Those of the person who uses the app are at the end, in the state
/// [WidgetState.selected]. So a style can have a color for both:
///
/// ```dart
/// style: const Style(
///   color: Color(0xFFE4E4E7),
///   selected: Style(color: Color(0xFF2563EB)),
/// )
/// ```
///
/// It already has some space below it. If one person writes several messages,
/// say with [position] that they belong together. For a whole list,
/// [RawChatMessage.runPositionsOf] finds that out.
///
/// A screen reader reads all of it as one sentence: who has written it, the
/// text, the time and the status.
class StyledMessageBubble extends StatelessWidget {
  /// Creates a message.
  const StyledMessageBubble({
    super.key,
    required this.text,
    this.outgoing = false,
    this.position = RawChatRunPosition.single,
    this.sender,
    this.time,
    this.status,
    this.onRetry,
    this.style,
    this.noteStyle,
    this.child,
  });

  /// What it says.
  final String text;

  /// Whether the person who uses the app has written it.
  final bool outgoing;

  /// Which place it has in a group of messages by the same person.
  final RawChatRunPosition position;

  /// Who has written it, if somebody else has. The name is above the first
  /// message of a group.
  final String? sender;

  /// When that was. It is below the last message of a group, written like the
  /// device of the person does it.
  final DateTime? time;

  /// How far an [outgoing] message has come. It is below the last message of a
  /// group, or below one that could not be sent.
  final RawChatStatus? status;

  /// Called by a button that says "Try again" in the language of the app. It is
  /// there if the message could not be sent.
  final VoidCallback? onRetry;

  /// What the box around the text looks like, on top of
  /// [StyledThemeData.messageBubble]. If the message could not be sent, it is
  /// in the state [WidgetState.error].
  ///
  /// The corners between two messages of a group are only a quarter as round.
  final Style? style;

  /// What the name, the time and the status look like, on top of
  /// [StyledThemeData.messageNote]. They have the same states.
  final Style? noteStyle;

  /// What is in the box instead of the [text], such as a picture. A screen
  /// reader only reads the text, so nothing in here can be a button.
  final Widget? child;

  @override
  Widget build(BuildContext context) => RawChatMessage(
    side: outgoing ? RawChatSide.outgoing : RawChatSide.incoming,
    text: text,
    position: position,
    sender: sender,
    time: time,
    status: status,
    onRetry: onRetry,
    builder: _build,
  );

  Widget _build(BuildContext context, RawChatMessageDetails details) {
    final RawChatMessageDetails(
      :opensRun,
      :closesRun,
      :isFailed,
      :timeLabel,
      :statusLabel,
    ) = details;
    final base = BaseLook.of(context);
    final states = {
      if (outgoing) WidgetState.selected,
      if (isFailed) WidgetState.error,
    };
    final look = _joined(
      context,
      lookOf(
        context,
        base: base,
        plain: Style(
          margin: EdgeInsets.only(bottom: closesRun ? 12 : 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: base.tint(0.08),
          shape: base.corners(2, 18),
          motion: base.motion,
          selected: Style(
            color: base.accent,
            textStyle: TextStyle(color: base.onAccent),
          ),
        ),
        part: (theme) => theme.messageBubble,
        own: style,
        states: states,
      ),
    );
    Widget note(String key, String text, EdgeInsets space) => Part(
      key: PartKey(key),
      look: lookOf(
        context,
        base: base,
        plain: Style(
          padding: space,
          textStyle: TextStyle(fontSize: 12, color: base.tint(0.7)),
          textAlign: outgoing ? TextAlign.end : TextAlign.start,
          motion: base.motion,
          error: Style(textStyle: TextStyle(color: base.errorText)),
        ),
        part: (theme) => theme.messageNote,
        own: noteStyle,
        states: states,
      ),
      states: states,
      child: ChangingText(
        text,
        alignment: outgoing
            ? AlignmentDirectional.topEnd
            : AlignmentDirectional.topStart,
      ),
    );
    final inside = lookInside(look);
    return Place(
      look: look,
      child: LimitedBox(
        maxWidth: Place.fieldWidth,
        child: _AtSide(
          isRight: _isRightIn(context),
          child: ComeAndGo(
            crossAxisAlignment: outgoing
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              if (sender case final sender? when opensRun && !outgoing)
                note('sender', sender, const EdgeInsets.fromLTRB(12, 0, 12, 4)),
              Part(
                key: const PartKey('text'),
                look: inside,
                states: states,
                ground: base.inside(inside).page,
                child: child ?? Text(text),
              ),
              if ([?timeLabel, ?statusLabel] case final notes
                  when notes.isNotEmpty && (closesRun || isFailed))
                note(
                  'note',
                  notes.join(' · '),
                  const EdgeInsets.fromLTRB(12, 4, 12, 0),
                ),
              if (details.retry case final retry?)
                Padding(
                  key: const PartKey('retry'),
                  padding: const EdgeInsets.only(top: 4),
                  child: StyledButton.secondary(
                    onPressed: retry,
                    child: Text(
                      RawWidgetsLocalizations.of(context).retryButtonLabel,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isRightIn(BuildContext context) =>
      outgoing == (Directionality.of(context) == TextDirection.ltr);

  /// The [look] with smaller corners where the group goes on.
  Style _joined(BuildContext context, Style look) {
    if (position == RawChatRunPosition.single) return look;
    final isRight = _isRightIn(context);
    final opens = position == RawChatRunPosition.first;
    final closes = position == RawChatRunPosition.last;
    Radius corner(Radius radius, {required bool isFree}) =>
        isFree ? radius : radius / 4;
    return look.merge(
      Style(
        shape: withCorners(
          context,
          look.shape,
          (corners) => BorderRadius.only(
            topLeft: corner(corners.topLeft, isFree: isRight || opens),
            topRight: corner(corners.topRight, isFree: !isRight || opens),
            bottomLeft: corner(corners.bottomLeft, isFree: isRight || closes),
            bottomRight: corner(
              corners.bottomRight,
              isFree: !isRight || closes,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('text', text))
      ..add(FlagProperty('outgoing', value: outgoing, ifTrue: 'outgoing'))
      ..add(EnumProperty<RawChatRunPosition>('position', position))
      ..add(StringProperty('sender', sender, defaultValue: null))
      ..add(DiagnosticsProperty<DateTime>('time', time, defaultValue: null))
      ..add(EnumProperty<RawChatStatus>('status', status, defaultValue: null));
  }
}

/// Puts a message at its side of a conversation. Nobody has to read lines from
/// one side to the other, so it gets four fifths of the width.
class _AtSide extends SingleChildRenderObjectWidget {
  const _AtSide({required this.isRight, required super.child});

  final bool isRight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAtSide(isRight);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderAtSide).isRight = isRight;
  }
}

class _RenderAtSide extends RenderShiftedBox {
  _RenderAtSide(this._isRight) : super(null);

  bool _isRight;
  set isRight(bool value) {
    if (value == _isRight) return;
    _isRight = value;
    markNeedsLayout();
  }

  static const _most = 0.8;

  /// Whole pixels, so that its edges are sharp.
  BoxConstraints _inside(BoxConstraints constraints) => constraints.copyWith(
    minWidth: 0,
    maxWidth: (constraints.maxWidth * _most).roundToDouble(),
  );

  Size _around(BoxConstraints constraints, Size child) =>
      constraints.constrain(Size(constraints.maxWidth, child.height));

  @override
  double computeMinIntrinsicWidth(double height) =>
      (super.computeMinIntrinsicWidth(height) / _most).ceilToDouble();

  @override
  double computeMaxIntrinsicWidth(double height) =>
      (super.computeMaxIntrinsicWidth(height) / _most).ceilToDouble();

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(
        _inside(BoxConstraints(maxWidth: width)).maxWidth,
      );

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _around(constraints, child!.getDryLayout(_inside(constraints)));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child!.getDryBaseline(_inside(constraints), baseline);

  @override
  void performLayout() {
    final child = this.child!
      ..layout(_inside(constraints), parentUsesSize: true);
    size = _around(constraints, child.size);
    (child.parentData! as BoxParentData).offset = Offset(
      _isRight ? size.width - child.size.width : 0,
      0,
    );
  }
}
