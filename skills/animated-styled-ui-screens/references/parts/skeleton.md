# Skeleton

## `StyledSkeleton`

What is in the place of something that is still loading.

```dart
StyledSkeleton(
  lines: 3,
  child: book == null ? null : Text(book.about),
)
```

With some `lines`, it looks like a text, and is as high as one. With a
`height`, it is a box, for example for a photo. A round one has a
`CircleBorder` as its `Style.shape`. All of them on a page pulse at the same
time.

If a whole page is loading, there is a `StyledStatusView` for that.

**`StyledSkeleton(…)`**

- `double? width`: How wide it is. Without this, it takes all the space that there is.
- `double? height`: How high the box is. Without this, there are `lines`.
- `int lines = 1`: How many lines of a text there are. They are as high as those of the texts around it, or as the `Style.textStyle` of its `style` says.
- `Style? style`: What the box or each line looks like, on top of `StyledThemeData.skeleton`.
- `String? semanticLabel`: What a screen reader says. Without this, it says nothing, because there can be many of them.
- `Widget? child`: What has loaded. As soon as there is something, it takes this place.

See also [`StyledStatusView`](status-view.md).
