# Sheet

## `showStyledBottomSheet`

Opens a sheet that comes from the bottom of the screen. In a wide window, it
is in the middle, like a dialog.

```dart
final color = await showStyledBottomSheet<Color>(
  context: context,
  title: 'Color',
  builder: (context) => ColorList(
    onChosen: (color) => Navigator.pop(context, color),
  ),
);
```

As in Flutter's `showModalBottomSheet`, `Navigator.pop` closes it, and the
future completes with what you pass to that. It also closes with a finger, a
tap above it, the escape key and the back button.

It is in front of the whole app, so also of a bar at the bottom.

The sheet is as high as its content. With `heightFractions`, it rests at
these heights instead, and a finger moves it from one to the next. They are
fractions of the space for a sheet and its margin, such as `[0.5, 1]`, and
it opens at the first one.

If there is too little space, the content scrolls below the `title`. With an
`isScrollable` of false, it has to do that itself: a `ListView` without a
controller also moves the sheet. Without a title, the `semanticLabel` is
what a screen reader calls the sheet.

The `style` goes on top of `StyledThemeData.sheet`, the `titleStyle` on top
of `StyledThemeData.dialogTitle`, and the `handleStyle` on top of
`StyledThemeData.sheetHandle`.

If it `morphs`, it doesn't slide onto the screen. It grows out of what
somebody has just pressed, see `showStyledDialog`.

The bottom of a wide window is far away from what opens the sheet, and a
mouse doesn't pull anything down. So if the window is at least `dialogFrom`
wide, the sheet is in the middle, up to 560 wide. There, it looks as
`StyledThemeData.dialog` says, with the `style` on top of that, and it has no
handle. It is as high as its content, up to the last of the
`heightFractions`. When somebody makes the window wider or narrower, the
sheet moves to its new place. With null, it always is at the bottom.

**`showStyledBottomSheet(…) → Future<T?>`**

- `required BuildContext context`
- `required WidgetBuilder builder`
- `String? title`
- `double? dialogFrom = 600`
- `List<double>? heightFractions`
- `Style? style`
- `Style? titleStyle`
- `Style? handleStyle`
- `String? semanticLabel`
- `bool isScrollable = true`
- `bool showDragHandle = true`
- `bool enableDrag = true`
- `bool barrierDismissible = true`
- `Color barrierColor = const Color(0x66000000)`
- `bool? morphs`

See also [`showStyledDialog`](dialog.md).
