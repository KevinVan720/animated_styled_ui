import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/components/kbd.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/in_text.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Lets the words that a field suggests fade in, and draws the key that takes
/// them.
///
/// If a text already fills its line, it moves over for that. So the words always
/// get up to half of the line, if they need that.
class Suggesting extends StatefulWidget {
  /// Creates what a field needs to suggest something.
  const Suggesting({
    super.key,
    required this.look,
    required this.focusNode,
    required this.isOneLine,
    required this.builder,
  });

  /// What the suggested words look like.
  final Style look;

  /// The focus of the field. It only suggests something while it has that.
  final FocusNode focusNode;

  /// Whether the field has only one line. Otherwise, the key is part of the
  /// text, and Flutter already makes it larger with that.
  final bool isOneLine;

  /// Builds the field.
  final Widget Function(SuggestingState words) builder;

  @override
  State<Suggesting> createState() => SuggestingState();
}

/// The state of a [Suggesting].
class SuggestingState extends State<Suggesting>
    with SingleTickerProviderStateMixin {
  String? _words;

  /// How much of the words can be seen, and how much that was when the field was
  /// built. Most fields never have any.
  Glide? _glide;
  double get _there => _glide?.values.single.clamp(0, 1) ?? 0;
  double _before = 0;

  /// What takes the words, and what is in there with its full width.
  final _button = GlobalKey(), _key = GlobalKey();

  StyleMotion get _motion =>
      motionIn(context, widget.look.motion ?? const StyleMotion.spring());

  /// What the words look like at the moment, apart from that.
  late TextStyle _look;

  /// The style of the words at the moment.
  TextStyle get style {
    final color = _look.color;
    return _look.copyWith(color: color?.withValues(alpha: color.a * _there));
  }

  /// Has to be called with the [words] that are there while the field is built.
  void show(String? words) {
    if (words == _words) return;
    _words = words;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted || words != _words) return;
      final glide = _glide ??= Glide(
        vsync: this,
        places: const [0],
        padding: EdgeInsets.zero,
      )..addListener(_onGlide);
      // They come softly, but are gone at once.
      if (words == null) {
        glide.moveTo(const [0], EdgeInsets.zero, StyleMotion.none);
      } else {
        glide.moveTo(const [1], EdgeInsets.zero, steady(_motion));
      }
      _onGlide();
    });
  }

  void _onGlide() {
    final there = _there;
    _makeRoom(_before == 1 ? 1 : (there - _before) / (1 - _before));
    if (there == _before) return;
    setState(() => _before = there);
    if (_glide!.isMoving) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _makeRoom(1));
  }

  EditableTextState? get _field =>
      widget.focusNode.context?.findAncestorStateOfType<EditableTextState>();

  /// Moves a long text this [share] of its way, while the key slides in at the
  /// end of the line.
  void _makeRoom(double share) {
    if (!mounted || !widget.isOneLine || _words == null) return;
    final field = _field, key = _key.currentContext?.size;
    if (field == null || key == null) return;
    final RenderEditable(:size, :offset, :maxScrollExtent, :plainText) =
        field.renderEditable;
    double endOf(TextPosition position) =>
        field.renderEditable.getLocalRectForCaret(position).right;
    final room = size.width - key.width * (1 - _before);
    final way =
        min(
          endOf(TextPosition(offset: plainText.length)),
          endOf(field.textEditingValue.selection.extent) + room / 2,
        ) -
        room;
    if (way <= 0) return;
    offset.jumpTo(min(offset.pixels + way * share, maxScrollExtent));
  }

  /// Builds what takes the words, right after them.
  Widget buildKey(BuildContext context, VoidCallback take) => GestureDetector(
    key: _button,
    behavior: HitTestBehavior.opaque,
    onTap: take,
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widget.isOneLine ? _there : 1,
      heightFactor: 1,
      child: Padding(
        key: _key,
        padding: const EdgeInsetsDirectional.only(start: 8),
        child: Opacity(
          opacity: _there,
          child: widget.isOneLine
              ? GrowsWithText(builder: _buildKey)
              : MediaQuery.withNoTextScaling(
                  child: Builder(builder: _buildKey),
                ),
        ),
      ),
    ),
  );

  Widget _buildKey(BuildContext context) {
    final base = BaseLook.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    return Part(
      look: lookOf(
        context,
        base: base,
        plain: plainKey(context, base),
        part: (theme) => theme.kbd,
        // It has to fit into a line of the text.
        always: Style(
          width: isOnComputer ? null : scaler.scale(32),
          height: scaler.scale(18),
          minWidth: 0,
          minHeight: 0,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          textStyle: const TextStyle(fontSize: 11, height: 1),
        ),
      ),
      child: Center(
        widthFactor: isOnComputer ? 1 : null,
        child: isOnComputer
            ? const Text('Tab')
            : StyledGlyph(RawGlyph.chevronEnd, size: scaler.scale(12)),
      ),
    );
  }

  @override
  void dispose() {
    _glide?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Reach(
    words: this,
    least: RawTapTargets.of(context).sizeOn().height,
    child: Morphing(
      value: widget.look.textStyle ?? const TextStyle(),
      between: (from, to, t) => TextStyle.lerp(from, to, t)!,
      motion: _words == null ? StyleMotion.none : _motion,
      builder: (context, look) => ListenableBuilder(
        listenable: look,
        builder: (context, _) {
          _look = look.value;
          return widget.builder(this);
        },
      ),
    ),
  );
}

/// The key is only as high as a line of the text. This also lets a finger touch
/// it above and below that, where there is no text.
class _Reach extends SingleChildRenderObjectWidget {
  const _Reach({required this.words, required this.least, super.child});

  final SuggestingState words;

  /// How high anything should be for a finger.
  final double least;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReach(words, least);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderReach).least = least;
}

class _RenderReach extends RenderProxyBox {
  _RenderReach(this._words, this.least);

  final SuggestingState _words;
  double least;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      super.hitTestChildren(result, position: _meant(position));

  /// The place that a finger here is meant for.
  Offset _meant(Offset position) {
    final button = _words._button.currentContext?.findRenderObject();
    final text = _words._field?.renderEditable;
    if (button is! RenderBox || text == null) return position;
    Rect placeOf(RenderBox box) => MatrixUtils.transformRect(
      box.getTransformTo(this),
      Offset.zero & box.size,
    );
    final key = placeOf(button);
    if (position.dx < key.left || position.dx >= key.right) return position;
    // It is in the last line, and often that is also the first one.
    final more = max(0.0, (least - key.height) / 2);
    final isInFirst =
        key.center.dy < placeOf(text).top + text.preferredLineHeight;
    final top = isInFirst ? key.top - more : key.top;
    return position.dy < top || position.dy >= key.bottom + more
        ? position
        : Offset(position.dx, key.center.dy);
  }
}
