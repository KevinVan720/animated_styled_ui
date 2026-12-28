import 'dart:math' show max, min, pi, pow;
import 'dart:ui' show BoxHeightStyle, TextBox;

import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Some words on one line of a text, which are on their way.
typedef ArrivingWords = ({
  /// Where they will stand on the canvas.
  Rect box,

  /// How much of them is there. A motion that bounces also goes beyond 1.
  double presence,

  /// The direction in which somebody reads them.
  TextDirection direction,
});

/// The words of a text that are on their way in this frame, in the order in
/// which somebody reads them.
///
/// Whatever draws them writes them down here, for those that go along.
class Arrivals {
  /// What the words look like before they come.
  Style hidden = const Style();

  /// The words, once they are drawn.
  final words = <ArrivingWords>[];

  /// Moves [words] from where they will stand to where they are now.
  Matrix4 wayOf(ArrivingWords words) {
    final (:box, :presence, :direction) = words;
    final Style(:offset, :offsetFraction, :scale, :turns) = hidden;
    final rest = 1 - presence;
    final Offset(:dx, :dy) = offsetFraction ?? Offset.zero;
    final way =
        (offset ?? Offset.zero) + Offset(dx * box.width, dy * box.height);
    final middle = (hidden.transformAlignment ?? Alignment.center)
        .resolve(direction)
        .withinRect(box);
    final place = middle + way * rest;
    final size = 1 - (1 - (scale ?? 1)) * rest;
    return Matrix4.translationValues(place.dx, place.dy, 0)
      ..rotateZ((turns ?? 0) * rest * 2 * pi)
      ..scaleByDouble(size, size, 1, 1)
      ..translateByDouble(-middle.dx, -middle.dy, 0, 1);
  }
}

/// A small widget in a text, which comes in along with the words around it.
class AmongWords extends SingleChildRenderObjectWidget {
  /// Creates a widget that comes in along with its words.
  const AmongWords({super.key, required this.arrivals, required super.child});

  /// The words that are on their way.
  final Arrivals arrivals;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAmongWords(arrivals);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderAmongWords).arrivals = arrivals;
}

class _RenderAmongWords extends RenderProxyBox {
  _RenderAmongWords(this.arrivals);

  Arrivals arrivals;

  /// While it comes, it is a layer.
  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    final middle = offset + size.center(Offset.zero);
    for (final (:box, :presence, :direction) in arrivals.words) {
      if (!box.contains(middle)) continue;
      final own = (
        box: offset & size,
        presence: presence,
        direction: direction,
      );
      // It is only drawn from half of the way on.
      final visible = (2 * presence - 1).clamp(0.0, 1.0);
      layer = context.pushTransform(
        needsCompositing,
        Offset.zero,
        arrivals.wayOf(own),
        (context, _) =>
            context.pushOpacity(offset, (visible * 255).round(), super.paint),
        oldLayer: layer as TransformLayer?,
      );
      return;
    }
    layer = null;
    super.paint(context, offset);
  }
}

/// What a [Written] consists of.
enum WrittenSlot {
  /// The text itself.
  text,

  /// What is after the last word.
  cursor,
}

/// Puts a [cursor] after the last word of a [text] that is still being written.
///
/// While words come in, it goes along with them. At the end of a line, it goes
/// away, and comes back on the next one.
class Written
    extends SlottedMultiChildRenderObjectWidget<WrittenSlot, RenderBox> {
  /// Creates a text with a cursor.
  const Written({
    super.key,
    required this.arrivals,
    required this.isNew,
    required this.waits,
    required this.isDone,
    required this.text,
    required this.cursor,
  });

  /// The words that are on their way.
  final Arrivals arrivals;

  /// Whether the words that it starts with also come in.
  final bool isNew;

  /// Whether new words come in, and are not just there.
  final bool waits;

  /// Whether the [cursor] is on its way out, so that it needs no space.
  final bool isDone;

  /// The text. There has to be one paragraph in it.
  final Widget text;

  /// What is after the text, if there is anything.
  final Widget? cursor;

  @override
  Iterable<WrittenSlot> get slots => WrittenSlot.values;

  @override
  Widget? childForSlot(WrittenSlot slot) => switch (slot) {
    WrittenSlot.text => text,
    WrittenSlot.cursor => cursor,
  };

  @override
  SlottedContainerRenderObjectMixin<WrittenSlot, RenderBox> createRenderObject(
    BuildContext context,
  ) => _RenderWritten(arrivals, isDone, isNew: isNew, waits: waits);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderWritten)
        ..waits = waits
        ..isDone = isDone;
}

/// Where the cursor is: at a line without any width, which is as high as the
/// line of the text there. It is smaller where it comes or goes.
typedef _Place = ({Rect line, double scale});

/// A line that the cursor goes along, from one place to another one.
typedef _Line = ({
  Rect from,
  Rect to,

  /// How long its way is with the first words on the line, if it comes from
  /// another line, and with the last ones.
  double first,
  double last,
});

/// Where some letters are, one box for each line.
typedef _BoxesOf = List<TextBox> Function(
  TextSelection letters, {
  BoxHeightStyle boxHeightStyle,
});

class _RenderWritten extends RenderBox
    with SlottedContainerRenderObjectMixin<WrittenSlot, RenderBox> {
  _RenderWritten(
    this.arrivals,
    this._isDone, {
    required this.isNew,
    required this.waits,
  });

  final Arrivals arrivals;
  final bool isNew;
  bool waits;

  bool _isDone;
  set isDone(bool value) {
    if (value == _isDone) return;
    _isDone = value;
    markNeedsLayout();
  }

  RenderBox get _text => childForSlot(WrittenSlot.text)!;
  RenderBox? get _cursor => childForSlot(WrittenSlot.cursor);

  /// What has the lines of the text.
  RenderParagraph get _paragraph {
    RenderObject box = _text;
    while (box is! RenderParagraph) {
      late RenderObject inside;
      box.visitChildren((child) => inside = child);
      box = inside;
    }
    return box;
  }

  bool get _isRtl => _paragraph.textDirection == TextDirection.rtl;

  InlineSpan? _span;
  String _plain = '';

  /// All letters that have arrived, or are on their way.
  String get _letters {
    final span = _paragraph.text;
    if (!identical(span, _span)) {
      _span = span;
      _plain = span.toPlainText(includeSemanticsLabels: false);
    }
    return _plain;
  }

  @override
  double computeMinIntrinsicWidth(double height) => max(
    _text.getMinIntrinsicWidth(height),
    _isDone ? 0 : _cursor?.getMinIntrinsicWidth(double.infinity) ?? 0,
  );

  @override
  double computeMaxIntrinsicWidth(double height) => max(
    _text.getMaxIntrinsicWidth(height),
    getDryLayout(const BoxConstraints()).width,
  );

  @override
  double computeMinIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final text = _text.getDryLayout(constraints), cursor = _cursor;
    if (cursor == null || _isDone) return text;
    final lines = _measure(constraints);
    final last = _lineBefore(_letters.length, lines.getBoxesForSelection);
    final own = cursor.getDryLayout(
      BoxConstraints(maxHeight: last?.height ?? lines.height),
    );
    lines.dispose();
    return constraints.constrain(
      _sizeWith(text, last, own, maxWidth: constraints.maxWidth),
    );
  }

  /// The lines that the text would have in this space.
  TextPainter _measure(BoxConstraints constraints) {
    final paragraph = _paragraph;
    final space = BoxConstraints(maxWidth: constraints.maxWidth);
    final widgets = <PlaceholderDimensions>[];
    var child = paragraph.firstChild;
    while (child != null) {
      final span = (child.parentData! as TextParentData).span!;
      widgets.add(
        PlaceholderDimensions(
          size: child.getDryLayout(space),
          alignment: span.alignment,
          baseline: span.baseline,
          baselineOffset: span.alignment == PlaceholderAlignment.baseline
              ? child.getDryBaseline(space, span.baseline!)
              : null,
        ),
      );
      child = paragraph.childAfter(child);
    }
    return TextPainter(
        text: paragraph.text,
        textAlign: paragraph.textAlign,
        textDirection: paragraph.textDirection,
        textScaler: paragraph.textScaler,
        locale: paragraph.locale,
        strutStyle: paragraph.strutStyle,
        textHeightBehavior: paragraph.textHeightBehavior,
      )
      ..setPlaceholderDimensions(widgets)
      ..layout(minWidth: constraints.minWidth, maxWidth: constraints.maxWidth);
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _text.getDryBaseline(constraints, baseline);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _text.getDistanceToActualBaseline(baseline);

  @override
  void performLayout() {
    final text = _text..layout(constraints, parentUsesSize: true);
    var needed = text.size;
    if (_cursor case final cursor?) {
      final last = _lineBefore(_letters.length);
      cursor.layout(
        BoxConstraints(maxHeight: last?.height ?? _emptyHeight),
        parentUsesSize: true,
      );
      needed = _sizeWith(
        needed,
        last,
        cursor.size,
        maxWidth: constraints.maxWidth,
      );
    }
    size = constraints.constrain(needed);
    (text.parentData! as BoxParentData).offset = Offset(
      _isRtl ? size.width - text.size.width : 0,
      0,
    );
  }

  /// How much space there has to be for a [text] with a [cursor] after its
  /// [last] line.
  Size _sizeWith(
    Size text,
    Rect? last,
    Size cursor, {
    required double maxWidth,
  }) {
    final Size(:width, :height) = text;
    if (_isDone) return text;
    if (last == null) return Size(max(width, cursor.width), height);
    final end = _isRtl ? width - last.left : last.right;
    return end + cursor.width <= maxWidth + _rounding
        ? Size(max(width, end + cursor.width), height)
        // It is as wide as any text that needs more than one line.
        : Size(maxWidth, max(height, last.bottom + last.height));
  }

  /// The size of a text is rounded to whole pixels, but the places of its
  /// letters are not.
  static const _rounding = 0.5;

  /// How far a [line] is from where the text begins.
  double _wayTo(Rect line) => _isRtl ? _text.size.width - line.left : line.left;

  /// The line that is this far from where the text begins.
  Rect _lineAt(double way, {required double top, required double height}) =>
      Rect.fromLTWH(_isRtl ? _text.size.width - way : way, top, 0, height);

  /// Whether there is enough space for the cursor after this [line].
  bool _fitsAfter(Rect line) =>
      _wayTo(line) + (_cursor?.size.width ?? 0) <=
      constraints.maxWidth + _rounding;

  /// Where the cursor stands on a line without any words.
  Rect _emptyLine({required double top, required double height}) {
    final share = switch (_paragraph.textAlign) {
      TextAlign.start || TextAlign.justify => 0.0,
      TextAlign.center => 0.5,
      TextAlign.end => 1.0,
      TextAlign.left => _isRtl ? 1.0 : 0.0,
      TextAlign.right => _isRtl ? 0.0 : 1.0,
    };
    final space = max(0.0, _text.size.width - (_cursor?.size.width ?? 0));
    return _lineAt(space * share, top: top, height: height);
  }

  Rect _nextLineAfter(Rect line) =>
      _emptyLine(top: line.bottom, height: line.height);

  /// The first or the last edge of a [box] with words.
  Rect _edgeOf(Rect box, {required bool isEnd}) {
    final x = isEnd == _isRtl ? box.left : box.right;
    return Rect.fromLTRB(x, box.top, x, box.bottom);
  }

  /// Whether two boxes are on the same line.
  static bool _isBeside(Rect a, Rect b) =>
      a.top < b.center.dy && b.center.dy < a.bottom;

  /// The line with the letter before this place in the text, up to there. Null
  /// if there is none.
  Rect? _lineBefore(int at, [_BoxesOf? boxesOf]) {
    if (at == 0) return null;
    final boxes = (boxesOf ?? _paragraph.getBoxesForSelection)(
      // Hardly any line has more letters than this.
      TextSelection(baseOffset: max(0, at - 1000), extentOffset: at),
      boxHeightStyle: BoxHeightStyle.max,
    );
    Rect? line;
    for (final box in boxes) {
      final rect = box.toRect();
      line = line != null && _isBeside(line, rect)
          ? line.expandToInclude(rect)
          : rect;
    }
    return line;
  }

  /// How high the first line is as long as it has no letters.
  double get _emptyHeight => _paragraph.textSize.height;

  Rect _endOf(Rect? line) => line == null
      ? _emptyLine(top: 0, height: _emptyHeight)
      : _edgeOf(line, isEnd: true);

  /// Where the cursor stands after everything before this place in the text.
  Rect _placeAfter(int at) {
    final end = _endOf(_lineBefore(at));
    return _fitsAfter(end) ? end : _nextLineAfter(end);
  }

  /// The letters of the last frame, and after how many of them the words come
  /// that only waited for their turn then.
  String? _seen;
  int? _waitsFrom;

  /// Finds out where the cursor is now. The text starts at this [offset].
  _Place _find(Offset offset) {
    final letters = _letters;
    if (!identical(letters, _seen)) {
      final before = _seen ?? (isNew ? '' : letters);
      final same = min(_waitsFrom ?? before.length, _sameIn(before, letters));
      _seen = letters;
      _waitsFrom = waits ? same : null;
    }
    if (arrivals.words.isEmpty) {
      return (line: _placeAfter(_waitsFrom ?? letters.length), scale: 1);
    }
    _waitsFrom = null;
    final (:lines, :way) = _wayAlong([
      for (final (:box, :presence, :direction) in arrivals.words)
        (box: box.shift(-offset), presence: presence, direction: direction),
    ]);
    var left = way;
    Rect? before;
    for (final (index, (:from, :to, :first, :last)) in lines.indexed) {
      final length = _wayTo(to) - _wayTo(from);
      final isLast = index == lines.length - 1;
      if (left >= length && !isLast) {
        left -= length;
        before = to;
        continue;
      }
      final done = min(left, length);
      final place = from.shift(Offset(_isRtl ? -done : done, 0));
      final next = isLast && !_fitsAfter(to) ? _nextLineAfter(to) : null;
      // With the first word of a line, it comes from the line before. With the
      // last one, it goes to the next line. That can be the same word.
      final start = length - last;
      return switch ((before, next)) {
        (final before?, final next?) when start <= 0 => _between(
          before,
          next,
          done / max(1, length),
        ),
        (final before?, _) when done < first => _between(
          before,
          place,
          done / first,
        ),
        (_, final next?) when done >= start => _between(
          place,
          next,
          (done - start) / max(1, last),
        ),
        _ => (line: place, scale: 1),
      };
    }
    return (line: lines.last.to, scale: 1);
  }

  /// The lines that the cursor goes along while [words] come in, and how far it
  /// is on its way in all of them together.
  ///
  /// The first line begins where it stood before, the others where their words
  /// begin.
  ({List<_Line> lines, double way}) _wayAlong(List<ArrivingWords> words) {
    final line = _lineBefore(
      [
        for (final word in words)
          if (word.presence == words.first.presence) _startOf(word),
      ].reduce(min),
    );
    final end = _endOf(line), fits = _fitsAfter(end);
    final start = fits ? end : _nextLineAfter(end);
    final lines = <_Line>[(from: start, to: start, first: 0, last: 0)];
    // The first word of a line that isn't aligned at its start begins somewhere
    // else than the cursor stood on the empty line.
    var isEmpty = line == null || !fits;
    var way = 0.0;
    for (final (:box, :presence, direction: _) in words) {
      final from = _edgeOf(box, isEnd: false), to = _edgeOf(box, isEnd: true);
      final isFirst =
          !_isBeside(lines.last.to, box) ||
          isEmpty && (from.left - start.left).abs() > 1;
      if (isFirst) lines.add((from: from, to: from, first: 0, last: 0));
      isEmpty = false;
      // In a text with two directions, new words can be before others.
      final line = lines.last, more = _wayTo(to) - _wayTo(line.to);
      if (more <= 0) continue;
      // It is faster than the words, so it isn't in front of their letters when
      // somebody can read them.
      way += more * (1 - pow(1 - presence.clamp(0, 1), 4));
      lines.last = (
        from: line.from,
        to: to,
        first: isFirst ? more : line.first,
        last: more,
      );
    }
    return (lines: lines, way: way);
  }

  /// It goes away at the end of a line, and comes back on another one.
  static _Place _between(Rect from, Rect to, double share) =>
      switch (2 * share.clamp(0.0, 1.0) - 1) {
        < 0 && final gone => (line: from, scale: -gone),
        final there => (line: to, scale: there),
      };

  /// The place in the text where some words begin.
  int _startOf(ArrivingWords words) {
    final (:box, presence: _, :direction) = words;
    final x = direction == TextDirection.rtl ? box.right - 0.5 : box.left + 0.5;
    return _paragraph.getPositionForOffset(Offset(x, box.center.dy)).offset;
  }

  /// How many letters at the start of both are the same.
  static int _sameIn(String a, String b) {
    final most = min(a.length, b.length);
    var count = 0;
    while (count < most && a.codeUnitAt(count) == b.codeUnitAt(count)) {
      count++;
    }
    return count;
  }

  /// How the cursor was drawn at last.
  Matrix4 _cursorAt = Matrix4.identity();

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      child == _cursor
      ? transform.multiply(_cursorAt)
      : super.applyPaintTransform(child, transform);

  @override
  void paint(PaintingContext context, Offset offset) {
    arrivals.words.clear();
    final text = (_text.parentData! as BoxParentData).offset;
    context.paintChild(_text, offset + text);
    final cursor = _cursor;
    if (cursor == null) {
      layer = null;
      return;
    }
    final (:line, :scale) = _find(offset + text);
    final Size(:width, :height) = cursor.size;
    final x = _isRtl ? line.left - width : line.left;
    final place = text + Offset(x, line.center.dy - height / 2);
    final middle = place + Offset(width / 2, height / 2);
    _cursorAt = Matrix4.translationValues(middle.dx, middle.dy, 0)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-width / 2, -height / 2, 0, 1);
    if (scale == 1) {
      layer = null;
      context.paintChild(cursor, offset + place);
    } else {
      layer = context.pushTransform(
        needsCompositing,
        offset,
        _cursorAt,
        (context, offset) => context.paintChild(cursor, offset),
        oldLayer: layer as TransformLayer?,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: (_text.parentData! as BoxParentData).offset,
        position: position,
        hitTest: (result, position) =>
            _text.hitTest(result, position: position),
      );

  /// Nobody has to hear that there is a cursor.
  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) => visitor(_text);
}
