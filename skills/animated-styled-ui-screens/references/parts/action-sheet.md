# Action sheet

## `showStyledActionSheet`

Shows what somebody can do with one thing. On a phone, this is a list at the
bottom of the screen, close to the thumb. If the window is at least
`dialogFrom` wide, it is in the middle.

```dart
final choice = await showStyledActionSheet(
  context: context,
  title: 'Lake.jpg',
  actions: const [
    StyledAlertAction(label: 'Share', value: Choice.share),
    StyledAlertAction(
      label: 'Delete',
      value: Choice.delete,
      isDestructiveAction: true,
    ),
  ],
);
```

The `title` and the `message` say what this is about. The future completes
with the value of the action that somebody has chosen.

Below the `actions`, there is always a button that only closes all of it.
Its text is the `cancelLabel`, or "Cancel" in the language of the app. The
escape key, the back button, a tap beside it and a finger that pulls it down
do the same, and the future completes with null. If the last two of them
shouldn't do that, it isn't `barrierDismissible`.

If there are more actions than fit on the screen, they scroll.

The `style` goes on top of `StyledThemeData.actionSheet`, the `titleStyle`
on top of `StyledThemeData.dialogTitle`, and the `itemStyle` on top of
`StyledThemeData.actionSheetItem`. The button that closes it has the form of
the other ones, but not their colors.

If it `morphs`, it grows out of what somebody has just pressed, see
`showStyledDialog`.

**`showStyledActionSheet(…) → Future<T?>`**

- `required BuildContext context`
- `String? title`
- `String? message`
- `required List<StyledAlertAction<T>> actions`
- `String? cancelLabel`
- `Style? style`
- `Style? titleStyle`
- `Style? itemStyle`
- `String? semanticLabel`
- `double? dialogFrom = 600`
- `bool barrierDismissible = true`
- `Color barrierColor = const Color(0x66000000)`
- `bool? morphs`

See also [`StyledAlertAction`](dialog.md), [`showStyledDialog`](dialog.md).
