# Side sheet

## `showStyledSideSheet`

Opens a sheet that comes from the side of the screen, for example with all
filters of a list.

```dart
final filter = await showStyledSideSheet<Filter>(
  context: context,
  title: 'Filters',
  builder: (context) => FilterForm(
    onDone: (filter) => Navigator.pop(context, filter),
  ),
);
```

As with a dialog, `Navigator.pop` closes it, and the future completes with
what you pass to that. It also closes with a finger, a tap beside it, the
escape key and the back button. It is in front of the whole app.

It is on the side where the lines of a text end, or on the other one if it
isn't `isAtEnd`. On a phone, some of the page can still be seen beside it.

Above the content, there is the `title` with a button that closes the sheet.
Without a title, all of the sheet is yours, and the `semanticLabel` is what
a screen reader calls it.

If there is too little space, the content scrolls. With an `isScrollable` of
false, it is as high as the sheet, and it has to scroll by itself. So it can
be a `Column` with a list and some buttons below it.

The `style` goes on top of `StyledThemeData.sideSheet`. Its `Style.width`
says how wide the sheet is. The `titleStyle` goes on top of
`StyledThemeData.dialogTitle`.

If it `morphs`, it doesn't slide onto the screen. It grows out of what
somebody has just pressed, see `showStyledDialog`.

**`showStyledSideSheet(…) → Future<T?>`**

- `required BuildContext context`
- `required WidgetBuilder builder`
- `String? title`
- `bool isAtEnd = true`
- `Style? style`
- `Style? titleStyle`
- `String? semanticLabel`
- `bool isScrollable = true`
- `bool enableDrag = true`
- `bool barrierDismissible = true`
- `Color barrierColor = const Color(0x66000000)`
- `bool? morphs`

See also [`showStyledDialog`](dialog.md).
