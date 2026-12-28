import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// A picture that fades in when it has loaded. Another one fades in over the
/// last one, which stays there until then.
class Pictures extends StatefulWidget {
  /// Creates a picture that fills its box.
  const Pictures({
    super.key,
    required this.image,
    this.fit = BoxFit.cover,
    this.drawn,
    this.instead,
  });

  /// The picture.
  final ImageProvider? image;

  /// How the [image] fills the box, if it has another form.
  final BoxFit fit;

  /// What tells apart what is there [instead] of an image, if that can be
  /// several things.
  final Object? drawn;

  /// What is there if there is no [image], or if it can't be loaded.
  final Widget? instead;

  @override
  State<Pictures> createState() => _PicturesState();
}

/// One of the pictures that there were.
class _Picture {
  _Picture(Pictures of, {this.isFirst = false})
    : image = of.image,
      fit = of.fit,
      drawn = of.drawn,
      instead = of.instead;

  final ImageProvider? image;
  final BoxFit fit;
  final Object? drawn;
  Widget? instead;

  /// Whether there was nothing before it.
  final bool isFirst;

  /// Whether there is something to see.
  bool isThere = false;
}

class _PicturesState extends State<Pictures> {
  /// All that can still be seen. The last one is the one that stays.
  late final _all = [_Picture(widget, isFirst: true)];

  @override
  void didUpdateWidget(Pictures oldWidget) {
    super.didUpdateWidget(oldWidget);
    final last = _all.last;
    if (widget.image == last.image &&
        widget.fit == last.fit &&
        widget.drawn == last.drawn) {
      last.instead = widget.instead;
      return;
    }
    _all
      // Nobody has seen these.
      ..removeWhere((picture) => !picture.isThere)
      ..add(_Picture(widget));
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

    final instead = picture.instead ?? const SizedBox.shrink();
    return switch (picture.image) {
      final image? => Image(
        image: image,
        fit: picture.fit,
        excludeFromSemantics: true,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, wasThere) =>
            layer(child, isThere: frame != null, isNew: !wasThere),
        errorBuilder: (context, error, stackTrace) =>
            layer(instead, isThere: true, isNew: true),
      ),
      null => layer(instead, isThere: true, isNew: false),
    };
  }
}
