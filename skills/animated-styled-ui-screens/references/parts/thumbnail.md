# Thumbnail

## `StyledThumbnail`

A small picture that opens large in front of the whole app.

```dart
final photos = [
  for (final photo in trip.photos)
    RawViewerImage(NetworkImage(photo.url), title: photo.name),
];

Wrap(
  spacing: 8,
  runSpacing: 8,
  children: [
    for (final (index, _) in photos.indexed)
      StyledThumbnail(images: photos, index: index),
  ],
)
```

The large picture comes out of the small one, and goes back into the one that
somebody has seen last. The small one can have any `Style.shape`, a frame or
a shadow, and it can be turned. All of that opens into the large one:

```dart
StyledThumbnail(
  images: photos,
  index: 0,
  style: const Style(shape: StarShapeBorder(corners: 8), turns: 0.02),
)
```

See `showStyledImageViewer` for what somebody can do there.

**`StyledThumbnail(…)`**

- `required List<RawViewerImage> images`: All pictures that somebody can go through after opening this one.
- `required int index`: Which of them this is.
- `Widget? child`: A small picture of your own. Without it, this is the `RawViewerImage.thumbnail` or the picture itself.
- `VoidCallback? onPressed`: What a tap does. Without this, it opens the viewer. You can also do that here, for example to add some buttons to it:

  ```dart
  onPressed: () => showStyledImageViewer(
    context: context,
    images: photos,
    initialIndex: index,
    actionsBuilder: (context, index) => [ShareButton(photos[index])],
  ),
  ```

- `String? semanticLabel`: What a screen reader says. Without this, it is the name of the picture.
- `FocusNode? focusNode`: Lets you give the picture the focus.
- `bool autofocus = false`: Whether the picture has the focus at the start.
- `Style? style`: What the box around the picture looks like, on top of `StyledThemeData.thumbnail`.

See also [`showStyledImageViewer`](image-viewer.md), [`RawViewerImage`](../raw.md#rawviewerimage).
