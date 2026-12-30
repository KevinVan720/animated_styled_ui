# Hold to confirm

## `StyledHoldToConfirm`

A button that somebody has to hold until it is full. This is for something
that should never happen by accident, such as deleting an account.

```dart
StyledHoldToConfirm(
  label: 'Hold to delete',
  doneLabel: 'Deleted',
  isDestructiveAction: true,
  onConfirm: () => api.delete(account),
)
```

If somebody lets go too early, it gets empty again, and says to keep holding.
When it is full, it calls `onConfirm`. As long as that takes, there is a
progress ring beside the words, and then a check mark. If there is an error,
it gets empty, and somebody can try it again.

The enter key and the space bar can also be held. A screen reader has two
buttons instead, one after the other.

After that, it stays as it is. With another `key`, it starts again.

**`StyledHoldToConfirm(…)`**

- `required String label`: What it does, such as "Hold to delete".
- `String? workingLabel`: What it says instead while `onConfirm` goes on, and when it is done. Without them, that is "Working" and "Done" in the language of the app.
- `String? doneLabel`: What it says instead while `onConfirm` goes on, and when it is done. Without them, that is "Working" and "Done" in the language of the app.
- `required RawConfirmCallback? onConfirm`: Called when it is full. If this returns a `Future`, the button shows that something goes on until that is there. Without this, it is disabled.
- `RawConfirmErrorCallback? onError`: Called with an error from `onConfirm`. Without this, Flutter reports it.
- `Duration duration = const Duration(milliseconds: 1100)`: How long somebody has to hold it.
- `Widget? icon`: What is before the `label`.
- `bool isDestructiveAction = false`: Whether nobody can undo it. Then it has the color of errors.
- `Style? style`: What the button looks like, on top of `StyledThemeData.holdToConfirm`. It is in the state `WidgetState.pressed` while somebody holds it, in the state `WidgetState.selected` after that, and in the state `WidgetState.error` if it has failed.
- `Style? fillStyle`: What fills it, on top of `StyledThemeData.holdToConfirmFill`. Its `Style.textStyle` is that of the words where it has come.
- `FocusNode? focusNode`: Lets you give it the focus.
- `bool autofocus = false`: Whether it has the focus at the start.

See also [`RawConfirmCallback`](../raw.md#rawconfirmcallback), [`RawConfirmErrorCallback`](../raw.md#rawconfirmerrorcallback).
