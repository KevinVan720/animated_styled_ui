import 'dart:async';
import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/focus_inside.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/soft_ends.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A wheel with options, or several beside each other that share what is behind
/// the row in the middle.
class Wheels extends StatefulWidget {
  /// Creates one or more wheels.
  const Wheels({
    super.key,
    required this.wheels,
    required this.rows,
    required this.onChanged,
    this.visibleCount = 5,
    this.style,
    this.itemStyle,
    this.indicatorStyle,
    this.arrange,
    this.focusNode,
    this.autofocus = false,
  });

  /// The options of each wheel, and what a screen reader calls it.
  final List<RawPickerColumn> wheels;

  /// The row in the middle of each wheel.
  final List<int> rows;

  /// Called with the rows in the middle of all wheels, each time another one
  /// gets there. Without it, they are disabled.
  final ValueChanged<List<int>>? onChanged;

  /// How many rows there are to see.
  final int visibleCount;

  /// What the box around the wheels, each row and the indicator look like, on
  /// top of the styles in the theme.
  final Style? style, itemStyle, indicatorStyle;

  /// Puts several wheels beside each other. Without it, all are as wide.
  final Widget Function(BuildContext context, List<Widget> wheels)? arrange;

  /// Gives the first wheel the focus.
  final FocusNode? focusNode;

  /// Whether the first wheel has the focus at the start.
  final bool autofocus;

  @override
  State<Wheels> createState() => _WheelsState();
}

class _WheelsState extends State<Wheels> {
  /// How far each wheel has turned.
  final _positions = <int, ScrollPosition>{};

  /// The wheels that a finger has turned and that haven't stopped yet, with the
  /// last row in the middle of each.
  final _turned = <int, int>{};

  /// What the app has heard since the wheels have stopped for the last time.
  List<int>? _told;

  /// ui_core tells it again when a wheel stops at a row that somebody has
  /// tapped, if the app didn't take that row. Once is enough.
  void _tell(List<int> rows) {
    if (listEquals(rows, _told)) return;
    _told = rows;
    widget.onChanged?.call(rows);
  }

  /// The options of each wheel. ui_core throws if there is only one left while
  /// somebody turns the wheel. So that one has an empty row below it until the
  /// wheel has stopped.
  List<RawPickerColumn> get _wheels => [
    for (final (index, wheel) in widget.wheels.indexed)
      if (wheel.itemCount == 1 && !wheel.looping && _isTurning(index))
        RawPickerColumn(
          itemCount: 2,
          itemLabel: (row) => row == 0 ? wheel.itemLabel(row) : '',
          isItemEnabled: (row) => row == 0 && wheel.isEnabled(row),
          semanticLabel: wheel.semanticLabel,
        )
      else
        wheel,
  ];

  bool _isTurning(int index) =>
      _positions[index]?.isScrollingNotifier.value ?? false;

  /// The row in the middle of a wheel now.
  int _middleOf(int index) {
    final RawPickerColumn(:itemCount, :looping) = widget.wheels[index];
    final row = (_positions[index]!.pixels / _Zoom.rowHeight).round();
    return looping ? row % itemCount : row.clamp(0, itemCount - 1);
  }

  @override
  void didUpdateWidget(Wheels oldWidget) {
    super.didUpdateWidget(oldWidget);
    final Wheels(:wheels, :rows) = widget;
    if (!listEquals(rows, oldWidget.rows)) _told = null;
    for (
      var index = 0;
      index < min(rows.length, oldWidget.rows.length);
      index++
    ) {
      final row = rows[index], last = oldWidget.rows[index];
      if (row != last &&
          wheels[index].itemLabel(row) ==
              oldWidget.wheels[index].itemLabel(last)) {
        // It has other options now. The one in the middle stays there.
        _positions[index]?.correctBy((row - last) * _Zoom.rowHeight);
      }
    }
    _turned.removeWhere((index, _) => index >= rows.length);
    if (widget.onChanged == null && _turned.isNotEmpty) {
      // Then a finger has to let go of it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        for (final index in [..._turned.keys]) {
          final position = _positions[index]!;
          position.jumpTo(position.pixels);
        }
      });
    }
  }

  /// ui_core only tells what is in the middle when a wheel has stopped. But
  /// somebody can go on before that, and they want what they have seen.
  bool _onScroll(int index, ScrollNotification scroll) {
    switch (scroll) {
      case ScrollStartNotification(dragDetails: _?):
        _turned[index] = widget.rows[index];
      case ScrollUpdateNotification() when _turned.containsKey(index):
        final row = _middleOf(index);
        if (row == _turned[index]) break;
        _turned[index] = row;
        if (row != widget.rows[index] && widget.wheels[index].isEnabled(row)) {
          _tell([...widget.rows]..[index] = row);
        }
      case ScrollEndNotification():
        _turned.remove(index);
        // The app may want another row than the one where the wheel is now. It
        // only finds out about that when it is built again.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // ui_core only looks where it has stopped in this moment, too.
          scheduleMicrotask(() => _told = null);
          if (mounted && !_isTurning(index)) setState(() {});
        });
      case _:
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final isEnabled = widget.onChanged != null;
    final states = {if (!isEnabled) WidgetState.disabled};
    final box = lookOf(
      context,
      base: base,
      plain: Style(
        padding: const EdgeInsets.all(4),
        shape: base.corners(),
        motion: base.slowMotion,
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.wheelPicker,
      own: widget.style,
      states: states,
    );
    final inBox = base.inside(box);
    final indicator = _indicator(context, inBox, states);
    final onIndicator = inBox.inside(indicator);
    final row = _row(context, inBox, states);
    final wheels = _wheels;
    final isShared = wheels.length > 1;
    return Place(
      look: box,
      usualWidth: Place.fieldWidth,
      child: Gliding(
        places: [_heightOf(context, row), widget.visibleCount.toDouble()],
        motion: row.motion,
        builder: (context, rows) => FocusInside(
          focusNode: widget.focusNode,
          isEnabled: isEnabled,
          child: OwnPlaces(
            child: RawPicker(
              columns: (_) => wheels,
              selection: widget.rows,
              // It can't be disabled in the middle of a drag.
              onChanged: isEnabled || _turned.isNotEmpty ? _tell : null,
              autofocus: widget.autofocus,
              itemExtent: _Zoom.rowHeight,
              visibleItemCount: widget.visibleCount,
              // Almost flat, so that all rows are easy to read.
              diameterRatio: 2.4,
              squeeze: 1,
              motion: rawMotionOf(slideIn(context, box.motion)),
              layoutBuilder: (context, wheels) => Part(
                look: lookInside(box, isWide: true),
                states: states,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (isShared)
                      _Middle(
                        rows: rows,
                        child: Part(look: indicator, states: states),
                      ),
                    if (widget.arrange case final arrange?)
                      arrange(context, wheels)
                    else
                      Row(
                        children: [
                          for (final wheel in wheels) Expanded(child: wheel),
                        ],
                      ),
                  ],
                ),
              ),
              columnBuilder: (context, wheel, child) {
                final own = _indicator(context, inBox, wheel.states);
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    _Middle(
                      rows: rows,
                      child: Part(
                        look: isShared ? _whatIsNewIn(own, indicator) : own,
                        states: wheel.states,
                      ),
                    ),
                    NotificationListener<ScrollNotification>(
                      onNotification: (scroll) =>
                          _onScroll(wheel.column, scroll),
                      child: SoftEnds(
                        axis: Axis.vertical,
                        length: 0.25,
                        child: _Zoom(rows: rows, child: child),
                      ),
                    ),
                  ],
                );
              },
              itemBuilder: (context, item) {
                _positions[item.column] = Scrollable.of(context).position;
                if (item.index >= widget.wheels[item.column].itemCount) {
                  return const SizedBox.shrink();
                }
                // The item itself doesn't always know that.
                final isChosen = item.index == _middleOf(item.column);
                final states = {
                  if (isChosen) WidgetState.selected,
                  if (isEnabled && !item.enabled) WidgetState.disabled,
                };
                return _Zoom(
                  rows: rows,
                  isRow: true,
                  child: Part(
                    look: _row(context, isChosen ? onIndicator : inBox, states)
                        .merge(
                          const Style(
                            width: double.infinity,
                            height: double.infinity,
                          ),
                        ),
                    states: states,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(item.label, softWrap: false),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// What is behind the row in the middle.
  Style _indicator(
    BuildContext context,
    BaseLook base,
    Set<WidgetState> states,
  ) => lookOf(
    context,
    base: base,
    plain: Style(
      color: base.tint(0.08),
      shape: base.corners(0.75),
      motion: base.motion,
      focused: base.focusRing,
    ),
    part: (theme) => theme.wheelIndicator,
    own: widget.indicatorStyle,
    states: states,
    answersTo: answersToPress,
  );

  Style _row(BuildContext context, BaseLook base, Set<WidgetState> states) =>
      lookOf(
        context,
        base: base,
        plain: Style(
          minHeight: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          childAlignment: Alignment.center,
          textStyle: TextStyle(
            fontSize: 16,
            color: base.tint(0.62),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          motion: base.motion,
          selected: Style(
            textStyle: TextStyle(color: base.ink, fontWeight: FontWeight.w600),
          ),
          disabled: BaseLook.disabled,
        ),
        part: (theme) => theme.wheelItem,
        own: widget.itemStyle,
        states: states,
      );

  /// All rows are as high, also if one of the texts is larger.
  double _heightOf(BuildContext context, Style row) =>
      row.height ??
      max(
        row.minHeight ?? 0,
        MediaQuery.textScalerOf(context).scale(row.textStyle?.fontSize ?? 16) *
                1.6 +
            paddingOf(context, row).vertical,
      );

  /// What is different in a [look] from what is there already below it.
  static Style _whatIsNewIn(Style look, Style below) {
    T? changed<T>(T? Function(Style look) part) =>
        part(look) == part(below) ? null : part(look);
    return Style(
      margin: look.margin,
      shape: look.shape,
      color: changed((look) => look.color),
      overlayColor: changed((look) => look.overlayColor),
      side: changed((look) => look.side),
      outline: changed((look) => look.outline),
      motion: look.motion,
    );
  }
}

/// Puts something behind the row in the middle of a wheel in a [Stack].
class _Middle extends StatelessWidget {
  const _Middle({required this.rows, required this.child});

  /// How high each row is, and how many there are to see.
  final Glide rows;

  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: Center(
      child: ListenableBuilder(
        listenable: rows,
        builder: (context, child) => SizedBox(
          width: double.infinity,
          height: max(0, rows.values.first),
          child: child,
        ),
        child: child,
      ),
    ),
  );
}

/// Makes the rows of a wheel higher or lower, without the wheel noticing it. It
/// would lose its place, and then turn back to it.
///
/// The wheel gets larger or smaller as a whole. And each row is as large as if
/// that hadn't happened.
class _Zoom extends SingleChildRenderObjectWidget {
  const _Zoom({required this.rows, this.isRow = false, required super.child});

  /// How high each row is for the wheel.
  static const rowHeight = 40.0;

  /// How high each row really is, and how many there are to see.
  final Glide rows;

  /// Whether the child is one of the rows, and not the wheel.
  final bool isRow;

  @override
  _RenderZoom createRenderObject(BuildContext context) =>
      _RenderZoom(rows, isRow: isRow);

  @override
  void updateRenderObject(BuildContext context, _RenderZoom renderObject) =>
      renderObject.rows = rows;
}

class _RenderZoom extends RenderProxyBox {
  _RenderZoom(this._rows, {required this.isRow});

  final bool isRow;

  Glide _rows;
  set rows(Glide value) {
    // It may have changed without telling it.
    markNeedsLayout();
    if (value == _rows) return;
    if (attached) {
      _rows.removeListener(markNeedsLayout);
      value.addListener(markNeedsLayout);
    }
    _rows = value;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _rows.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _rows.removeListener(markNeedsLayout);
    super.detach();
  }

  double get _scale {
    final scale = max(1, _rows.values.first) / _Zoom.rowHeight;
    return isRow ? 1 / scale : scale;
  }

  /// How high all rows are that there are to see.
  double get _height => max(0, _rows.values.first * _rows.values.last);

  @override
  double computeMinIntrinsicWidth(double height) => Place.fieldWidth;

  @override
  double computeMaxIntrinsicWidth(double height) => Place.fieldWidth;

  @override
  double computeMinIntrinsicHeight(double width) => _height;

  @override
  double computeMaxIntrinsicHeight(double width) => _height;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    Size(
      constraints.hasBoundedWidth ? constraints.maxWidth : Place.fieldWidth,
      _height,
    ),
  );

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => null;

  @override
  void performLayout() {
    final inside = isRow
        ? constraints
        : BoxConstraints.tightFor(height: _height).enforce(constraints);
    child!.layout(inside / _scale, parentUsesSize: true);
    size = inside.constrain(child!.size * _scale);
  }

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void paint(PaintingContext context, Offset offset) =>
      layer = context.pushTransform(
        needsCompositing,
        offset,
        _transform,
        super.paint,
        oldLayer: layer as TransformLayer?,
      );

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) =>
      transform.multiply(_transform);

  /// A finger can also tap beside the text of a row.
  @override
  bool hitTestSelf(Offset position) => isRow;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            child!.hitTest(result, position: position),
      );
}
