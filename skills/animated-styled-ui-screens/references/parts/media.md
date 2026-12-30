# Media

## `StyledMedia`

A picture that takes its space before it has loaded, so nothing jumps.

```dart
StyledMedia(
  image: const NetworkImage('https://example.com/lighthouse.jpg'),
  semanticLabel: 'A lighthouse in the evening',
  aspectRatio: 4 / 3,
  caption: const Text('Taken on our last day'),
)
```

It fades in when it has loaded. If it can't be loaded, there is an icon
instead. Another `image` fades in over the last one.

It is as wide as it can be. For a small one, give it a `Style.width`:

```dart
StyledMedia(
  image: cover,
  aspectRatio: 1,
  style: const Style(width: 40),
)
```

**`StyledMedia(…)`**

- `required ImageProvider? image`: The picture. If there is none, this is null, and there is an icon.
- `double aspectRatio = 16 / 9`: Its width divided by its height. If something around it says how large it has to be, this doesn't matter.
- `BoxFit fit = BoxFit.cover`: How the `image` fills the space, if it has another form.
- `Widget? caption`: What is below the picture, usually a `Text`.
- `Style? style`: What the box around the picture looks like, on top of `StyledThemeData.media`. Its `Style.color` can be seen until the picture has loaded, and its `Style.textStyle` has the color of the icon.
- `Style? captionStyle`: What the box around the `caption` looks like, on top of `StyledThemeData.mediaCaption`.
- `String? semanticLabel`: What a screen reader says for the picture, also if that is missing. Without this, it says nothing.
