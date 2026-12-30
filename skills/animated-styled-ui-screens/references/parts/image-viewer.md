# Image viewer

## `showStyledImageViewer`

Shows some pictures in front of the whole app, one at a time.

```dart
final last = await showStyledImageViewer(
  context: context,
  images: const [
    RawViewerImage(
      NetworkImage('https://example.com/bison.jpg'),
      title: 'Bison calf',
      caption: 'Yellowstone',
    ),
    RawViewerImage(
      NetworkImage('https://example.com/geyser.jpg'),
      title: 'Geyser',
    ),
  ],
);
```

A swipe or an arrow key goes to the next picture. A pinch, a double tap or
the wheel of a mouse makes it larger. The escape key, the back button, or a
finger that pulls the picture away closes the viewer. The future completes
with the index of the last picture then.

It starts with the one at the `initialIndex`, and tells `onIndexChanged`
about all others. If there is a `StyledThumbnail` of it on the page, the
picture opens out of that, and goes back into the one of the last picture.

The names of the pictures are in a bar above them, together with what the
`actionsBuilder` adds for the picture with this index, such as some
`StyledIconButton`s. All of them are small in a bar below. A tap on the
picture hides both bars.

The `style` is what is behind the pictures, on top of
`StyledThemeData.imageViewer`. The `barStyle` is that of both bars, on top of
`StyledThemeData.imageViewerBar`, and the `titleStyle` that of the name of a
picture, on top of `StyledThemeData.imageViewerTitle`. The `itemStyle` is
that of each small picture, on top of `StyledThemeData.imageViewerItem`. The
one that somebody sees is in the state `WidgetState.selected`.

**`showStyledImageViewer(…) → Future<int?>`**

- `required BuildContext context`
- `required List<RawViewerImage> images`
- `int initialIndex = 0`
- `List<Widget> Function(BuildContext context, int index)? actionsBuilder`
- `ValueChanged<int>? onIndexChanged`
- `Style? style`
- `Style? barStyle`
- `Style? titleStyle`
- `Style? itemStyle`

See also [`StyledThumbnail`](thumbnail.md), [`StyledIconButton`](icon-button.md), [`RawViewerImage`](../raw.md#rawviewerimage).
