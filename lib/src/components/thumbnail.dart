import 'dart:async' show unawaited;

import 'package:animated_styled_ui/src/components/image_viewer.dart';
import 'package:animated_styled_ui/src/flying_picture.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A small picture that opens large in front of the whole app.
///
/// ```dart
/// final photos = [
///   for (final photo in trip.photos)
///     RawViewerImage(NetworkImage(photo.url), title: photo.name),
/// ];
///
/// Wrap(
///   spacing: 8,
///   runSpacing: 8,
///   children: [
///     for (final (index, _) in photos.indexed)
///       StyledThumbnail(images: photos, index: index),
///   ],
/// )
/// ```
///
/// The large picture comes out of the small one, and goes back into the one that
/// somebody has seen last. The small one can have any [Style.shape], a frame or
/// a shadow, and it can be turned. All of that opens into the large one:
///
/// ```dart
/// StyledThumbnail(
///   images: photos,
///   index: 0,
///   style: const Style(shape: StarShapeBorder(corners: 8), turns: 0.02),
/// )
/// ```
///
/// See [showStyledImageViewer] for what somebody can do there.
class StyledThumbnail extends StatefulWidget {
  /// Creates a small picture of `images[index]`.
  const StyledThumbnail({
    super.key,
    required this.images,
    required this.index,
    this.child,
    this.onPressed,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.style,
  }) : assert(index >= 0, 'The first picture has the index 0.');

  /// All pictures that somebody can go through after opening this one.
  final List<RawViewerImage> images;

  /// Which of them this is.
  final int index;

  /// A small picture of your own. Without it, this is the
  /// [RawViewerImage.thumbnail] or the picture itself.
  final Widget? child;

  /// What a tap does. Without this, it opens the viewer. You can also do that
  /// here, for example to add some buttons to it:
  ///
  /// ```dart
  /// onPressed: () => showStyledImageViewer(
  ///   context: context,
  ///   images: photos,
  ///   initialIndex: index,
  ///   actionsBuilder: (context, index) => [ShareButton(photos[index])],
  /// ),
  /// ```
  final VoidCallback? onPressed;

  /// What a screen reader says. Without this, it is the name of the picture.
  final String? semanticLabel;

  /// Lets you give the picture the focus.
  final FocusNode? focusNode;

  /// Whether the picture has the focus at the start.
  final bool autofocus;

  /// What the box around the picture looks like, on top of
  /// [StyledThemeData.thumbnail].
  final Style? style;

  @override
  State<StyledThumbnail> createState() => _StyledThumbnailState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<RawViewerImage>('images', images))
      ..add(IntProperty('index', index))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _StyledThumbnailState extends State<StyledThumbnail> {
  final _small = SmallPicture();
  final _opener = Opener();

  @override
  void initState() {
    super.initState();
    SmallPicture.all.add(_small);
  }

  // A viewer that closes in the same frame must not look for it any more.
  @override
  void deactivate() {
    SmallPicture.all.remove(_small);
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    SmallPicture.all.add(_small);
  }

  void _open() => unawaited(
    showStyledImageViewer(
      context: context,
      images: widget.images,
      initialIndex: widget.index,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final StyledThumbnail(:images, :index, :child, :onPressed) = widget;
    final base = BaseLook.of(context);
    Style look(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: Style(
        width: 96,
        height: 96,
        color: base.tint(0.08),
        shape: base.corners(),
        side: BorderSide(color: base.tint(0.1)),
        clipBehavior: Clip.antiAlias,
        textStyle: TextStyle(color: base.tint(0.55)),
        motion: base.motion,
        // The picture covers its box, so another color of that would show
        // nothing.
        hovered: const Style(scale: 1.03),
        pressed: const Style(scale: 0.97),
        focused: base.focusRing,
      ),
      part: (theme) => theme.thumbnail,
      own: widget.style,
      states: states,
    );
    _small
      ..images = images
      ..index = index;
    return Place(
      look: look(const {}),
      child: ButtonReach(
        opener: _opener,
        child: RawThumbnail(
          key: _small.button,
          images: images,
          index: index,
          semanticLabel: widget.semanticLabel,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          onPressed: _opener.around(onPressed) ?? _open,
          builder: (context, states, _) {
            final inside = _small.look = lookInside(look(states));
            return Part(
              look: inside,
              states: states,
              ground: base.inside(inside).page,
              opener: _opener,
              child: SizedBox.expand(
                key: _small.picture,
                child: child ?? CoveringPicture(images[index]),
              ),
            );
          },
        ),
      ),
    );
  }
}
