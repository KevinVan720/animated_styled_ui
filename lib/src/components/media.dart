import 'dart:math' show max;

import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A picture that takes its space before it has loaded, so nothing jumps.
///
/// ```dart
/// StyledMedia(
///   image: const NetworkImage('https://example.com/lighthouse.jpg'),
///   semanticLabel: 'A lighthouse in the evening',
///   aspectRatio: 4 / 3,
///   caption: const Text('Taken on our last day'),
/// )
/// ```
///
/// It fades in when it has loaded. If it can't be loaded, there is an icon
/// instead. Another [image] fades in over the last one.
///
/// It is as wide as it can be. For a small one, give it a [Style.width]:
///
/// ```dart
/// StyledMedia(
///   image: cover,
///   aspectRatio: 1,
///   style: const Style(width: 40),
/// )
/// ```
class StyledMedia extends StatelessWidget {
  /// Creates a picture.
  const StyledMedia({
    super.key,
    required this.image,
    this.aspectRatio = 16 / 9,
    this.fit = BoxFit.cover,
    this.caption,
    this.style,
    this.captionStyle,
    this.semanticLabel,
  });

  /// The picture. If there is none, this is null, and there is an icon.
  final ImageProvider? image;

  /// Its width divided by its height. If something around it says how large it
  /// has to be, this doesn't matter.
  final double aspectRatio;

  /// How the [image] fills the space, if it has another form.
  final BoxFit fit;

  /// What is below the picture, usually a [Text].
  final Widget? caption;

  /// What the box around the picture looks like, on top of
  /// [StyledThemeData.media]. Its [Style.color] can be seen until the picture
  /// has loaded, and its [Style.textStyle] has the color of the icon.
  final Style? style;

  /// What the box around the [caption] looks like, on top of
  /// [StyledThemeData.mediaCaption].
  final Style? captionStyle;

  /// What a screen reader says for the picture, also if that is missing.
  /// Without this, it says nothing.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        width: double.infinity,
        color: base.tint(0.08),
        shape: base.corners(1.5),
        side: BorderSide(color: base.tint(0.1)),
        clipBehavior: Clip.antiAlias,
        textStyle: TextStyle(color: base.tint(0.55)),
        motion: base.slowMotion,
      ),
      part: (theme) => theme.media,
      own: style,
    );
    final picture = Gliding(
      places: [aspectRatio],
      motion: look.motion,
      builder: (context, ratio) => ListenableBuilder(
        listenable: ratio,
        builder: (context, child) => AspectRatio(
          aspectRatio: max(0.01, ratio.values.single),
          child: child,
        ),
        child: _Pictures(image: image, fit: fit),
      ),
    );
    return Place(
      look: look,
      usualWidth: Place.fieldWidth,
      child: _PictureAndCaption(
        picture: Semantics(
          container: semanticLabel != null,
          image: semanticLabel == null ? null : true,
          label: semanticLabel,
          child: ExcludeSemantics(
            child: Part(look: lookInside(look, isWide: true), child: picture),
          ),
        ),
        caption: ComeAndGo(
          children: [
            if (caption case final caption?)
              Part(
                key: const PartKey('caption'),
                look: lookOf(
                  context,
                  base: base,
                  plain: Style(
                    padding: const EdgeInsets.only(top: 8),
                    textStyle: TextStyle(fontSize: 12.5, color: base.tint(0.7)),
                    motion: base.motion,
                  ),
                  part: (theme) => theme.mediaCaption,
                  own: captionStyle,
                ),
                child: caption,
              ),
          ],
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<ImageProvider>('image', image))
      ..add(DoubleProperty('aspectRatio', aspectRatio))
      ..add(EnumProperty<BoxFit>('fit', fit, defaultValue: BoxFit.cover))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

/// One of the pictures that there were.
class _Picture {
  _Picture(this.image, this.fit, {this.isFirst = false});

  final ImageProvider? image;
  final BoxFit fit;

  /// Whether there was nothing before it.
  final bool isFirst;

  /// Whether there is something to see: the picture, or the icon if there is
  /// none.
  bool isThere = false;
}

/// The picture, and the one before it until the new one has loaded.
class _Pictures extends StatefulWidget {
  const _Pictures({required this.image, required this.fit});

  final ImageProvider? image;
  final BoxFit fit;

  @override
  State<_Pictures> createState() => _PicturesState();
}

class _PicturesState extends State<_Pictures> {
  late final _all = [_Picture(widget.image, widget.fit, isFirst: true)];

  @override
  void didUpdateWidget(_Pictures oldWidget) {
    super.didUpdateWidget(oldWidget);
    final _Pictures(:image, :fit) = widget;
    if (image == oldWidget.image && fit == oldWidget.fit) return;
    _all
      // Nobody has seen these.
      ..removeWhere((picture) => !picture.isThere)
      ..add(_Picture(image, fit));
  }

  /// This is called while the picture is built, so the others can only go away
  /// after that.
  void _onArrive(_Picture picture) {
    if (picture.isThere) return;
    picture.isThere = true;
    if (_all.length < 2) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      for (final picture in _all)
        KeyedSubtree(key: ObjectKey(picture), child: _build(picture)),
    ],
  );

  Widget _build(_Picture picture) {
    final isGone = picture != _all.last && _all.last.isThere;
    Widget layer(Widget child, {required bool isThere, required bool isNew}) {
      if (isThere) _onArrive(picture);
      return MovingBox(
        style: Style(
          motion: motionIn(context, BaseLook.of(context).slowMotion),
          hidden: const Style(opacity: 0),
        ),
        // One that is there from the start doesn't have to come.
        startsHidden: isNew || !picture.isFirst,
        hidden: !isThere || isGone,
        onEnd: isGone ? () => setState(() => _all.remove(picture)) : null,
        child: child,
      );
    }

    const icon = Center(
      child: FittedBox(child: StyledGlyph(StyledGlyph.picture, size: 28)),
    );
    return switch (picture.image) {
      final image? => Image(
        image: image,
        fit: picture.fit,
        excludeFromSemantics: true,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, wasThere) =>
            layer(child, isThere: frame != null, isNew: !wasThere),
        errorBuilder: (context, error, stackTrace) =>
            layer(icon, isThere: true, isNew: true),
      ),
      null => layer(icon, isThere: true, isNew: false),
    };
  }
}

/// A picture with something below it. If the height is given, the picture has
/// all of it that the other one doesn't need.
class _PictureAndCaption extends MultiChildRenderObjectWidget {
  _PictureAndCaption({required Widget picture, required Widget caption})
    : super(children: [picture, caption]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPictureAndCaption();
}

class _MediaParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderPictureAndCaption extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _MediaParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _MediaParentData> {
  RenderBox get _picture => firstChild!;
  RenderBox get _caption => lastChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _MediaParentData) {
      child.parentData = _MediaParentData();
    }
  }

  BoxConstraints _spaceForCaption(BoxConstraints constraints) =>
      constraints.copyWith(minWidth: constraints.maxWidth, minHeight: 0);

  ({Size picture, Size caption}) _sizes(
    BoxConstraints constraints,
    ChildLayouter layout,
  ) {
    final caption = layout(_caption, _spaceForCaption(constraints));
    return (
      picture: layout(
        _picture,
        constraints.deflate(EdgeInsets.only(bottom: caption.height)),
      ),
      caption: caption,
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final (:picture, :caption) = _sizes(
      constraints,
      ChildLayoutHelper.dryLayoutChild,
    );
    return constraints.constrain(
      Size(constraints.maxWidth, picture.height + caption.height),
    );
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    // The LimitedBox of Flutter forgets its limit when it is asked for this.
    final limits = constraints.hasBoundedWidth
        ? constraints
        : constraints.copyWith(maxWidth: Place.fieldWidth);
    final line = _caption.getDryBaseline(_spaceForCaption(limits), baseline);
    if (line == null) return null;
    final sizes = _sizes(limits, ChildLayoutHelper.dryLayoutChild);
    return sizes.picture.height + line;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final line = _caption.getDistanceToActualBaseline(baseline);
    return line == null ? null : line + _picture.size.height;
  }

  @override
  void performLayout() {
    final (:picture, :caption) = _sizes(
      constraints,
      ChildLayoutHelper.layoutChild,
    );
    (_caption.parentData! as _MediaParentData).offset = Offset(
      0,
      picture.height,
    );
    size = constraints.constrain(
      Size(constraints.maxWidth, picture.height + caption.height),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) => max(
    _picture.getMinIntrinsicWidth(double.infinity),
    _caption.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) => max(
    _picture.getMaxIntrinsicWidth(double.infinity),
    _caption.getMaxIntrinsicWidth(double.infinity),
  );

  @override
  double computeMinIntrinsicHeight(double width) =>
      _picture.getMinIntrinsicHeight(width) +
      _caption.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _picture.getMaxIntrinsicHeight(width) +
      _caption.getMaxIntrinsicHeight(width);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
