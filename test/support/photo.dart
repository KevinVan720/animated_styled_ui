import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A picture in one color, which doesn't have to be loaded.
class Photo extends ImageProvider<Photo> {
  const Photo(this.color);

  final Color color;

  /// Draws it.
  ImageInfo draw() {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(color, BlendMode.src);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(8, 8);
    picture.dispose();
    return ImageInfo(image: image);
  }

  /// When it is there.
  Future<ImageInfo> get arrival => SynchronousFuture(draw());

  /// Without the cache, nothing is left of it after a test.
  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    Photo key,
    ImageErrorListener handleError,
  ) => stream.setCompleter(OneFrameImageStreamCompleter(arrival));

  @override
  Future<Photo> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is Photo &&
      other.color == color;

  @override
  int get hashCode => color.hashCode;
}
