# Dialog

## `showStyledDialog`

Opens a dialog in front of the page.

```dart
final name = await showStyledDialog<String>(
  context: context,
  title: 'Rename',
  builder: (context) => RenameForm(
    onDone: (name) => Navigator.pop(context, name),
  ),
);
```

As in Flutter's `showDialog`, `Navigator.pop` closes it, and the future
completes with what you pass to that. A tap beside the dialog, the escape
key and the back button also close it, with null.

The `style` goes on top of `StyledThemeData.dialog`. Its
`Style.selfAlignment` says where the dialog is on the screen, its
`Style.margin` how close it can get to the edges, and its `Style.hidden` how
it opens and closes. The dialog always stays above the keyboard of a phone.

If there is too little space, the content scrolls below the `title`. With an
`isScrollable` of false, it has to do that itself, for example with a
`ListView`. Without a title, the `semanticLabel` is what a screen reader
calls the dialog.

The `titleStyle` goes on top of `StyledThemeData.dialogTitle`.

If it `morphs`, it grows out of what somebody has just pressed: a button, a
card, a row of a list, or an item of a menu. When it closes, it goes back
into that. The app doesn't have to say what it was. If there is nothing like
that, the dialog opens as always. The default is
`StyledThemeData.popupsMorph`.

The dialog has the themes and the texts of the page that opens it. It is in
front of the whole app, so also of a bar at the bottom.

**`showStyledDialog(…) → Future<T?>`**

- `required BuildContext context`
- `required WidgetBuilder builder`
- `String? title`
- `Style? style`
- `Style? titleStyle`
- `String? semanticLabel`
- `bool isScrollable = true`
- `bool barrierDismissible = true`
- `Color barrierColor = const Color(0x66000000)`
- `bool? morphs`

## `StyledAlertAction`

One of the buttons of `showStyledAlert`, or of an action sheet.

**`StyledAlertAction(…)`**

- `required String label`: Its text.
- `T? value`: What the future completes with that opened the alert or the sheet.
- `bool isDestructiveAction = false`: Whether it deletes something, or does something else that can't be undone. Then it has the color of an error, and it never has the focus at the start.
- `Style? style`: What only this button looks like, on top of `StyledThemeData.actionSheetItem` in an action sheet. In an alert, this is `StyledThemeData.button` or `StyledThemeData.destructiveButton` for the last one, and `StyledThemeData.secondaryButton` for all others.

## `showStyledAlert`

Asks something that somebody has to answer, or says something important.

```dart
final isSure = await showStyledAlert(
  context: context,
  title: 'Delete this photo?',
  message: 'You can not undo this.',
  actions: const [
    StyledAlertAction(label: 'Cancel', value: false),
    StyledAlertAction(
      label: 'Delete',
      value: true,
      isDestructiveAction: true,
    ),
  ],
);
```

The last one of the `actions` is the most important one, so it looks like
that. If they don't fit beside each other, they are above each other.

Below the `message`, there can be some more `content`, such as a text field.
The alert is as wide as the widest thing in it, so something that can't be
measured, such as a `ListView`, needs a `SizedBox` with a width.

Only an action closes the alert, or the escape key and the back button, with
null. If a tap beside it should do that too, set `barrierDismissible`.

An action always closes the alert. For a form that has to be right first,
use `showStyledDialog` with some buttons of your own.

The styles go on top of `StyledThemeData.dialog` and
`StyledThemeData.dialogTitle`. If it `morphs`, it grows out of what somebody
has just pressed, see `showStyledDialog`.

**`showStyledAlert(…) → Future<T?>`**

- `required BuildContext context`
- `required String title`
- `String? message`
- `Widget? content`
- `required List<StyledAlertAction<T>> actions`
- `Style? style`
- `Style? titleStyle`
- `bool barrierDismissible = false`
- `Color barrierColor = const Color(0x66000000)`
- `bool? morphs`
