import 'dart:async';
import 'dart:ui' as ui;

import 'package:animated_styled_ui/animated_styled_ui.dart' show RawViewerImage;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';

/// Two pictures to look at in front of the whole app.
final hills = [
  RawViewerImage(Drawn(), title: 'Blue hill', caption: 'In May'),
  RawViewerImage(Drawn(color: yellow), title: 'Yellow hill'),
];

/// A picture for tests: a [color] with a hill in front of it.
class Drawn extends ImageProvider<Drawn> {
  /// Creates a picture that is there at once, or as soon as it [isLoaded].
  Drawn({this.color = blue, Future<void>? isLoaded})
    : isLoaded = isLoaded ?? _now;

  static final _now = SynchronousFuture<void>(null);

  final Color color;

  /// If this fails, the picture does, too.
  final Future<void> isLoaded;

  @override
  Future<Drawn> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(Drawn key, ImageDecoderCallback decode) =>
      _Completer(this);

  /// Nothing remembers it, so it is gone after the test.
  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    Drawn key,
    ImageErrorListener handleError,
  ) => stream.setCompleter(
    loadImage(key, PaintingBinding.instance.instantiateImageCodecWithSize),
  );

  ui.Image _draw() {
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawColor(color, BlendMode.src)
      ..drawCircle(const Offset(48, 90), 50, Paint()..color = green);
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(96, 72);
    } finally {
      picture.dispose();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Drawn && other.color == color && other.isLoaded == isLoaded;

  @override
  int get hashCode => Object.hash(color, isLoaded);
}

/// Loads a picture, as long as somebody is interested in it.
class _Completer extends ImageStreamCompleter {
  _Completer(Drawn drawn) {
    drawn.isLoaded.then(
      (_) {
        if (!_isGone) setImage(ImageInfo(image: drawn._draw()));
      },
      onError: (Object error) {
        if (!_isGone) reportError(exception: error);
      },
    );
  }

  bool _isGone = false;

  @override
  void onDisposed() {
    _isGone = true;
    super.onDisposed();
  }
}
