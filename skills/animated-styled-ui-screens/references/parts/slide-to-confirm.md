# Slide to confirm

## `StyledSlideToConfirm`

A thumb that somebody slides to the end of a track. This is for something
that should never happen by accident, such as a payment.

```dart
StyledSlideToConfirm(
  label: r'Slide to pay $48',
  doneLabel: r'Paid $48',
  onConfirm: () => shop.pay(order),
)
```

If somebody lets go of the thumb too early, it goes back. At the end, it
calls `onConfirm`. As long as that takes, a part of a line runs around in the
thumb, and then there is a check mark. If there is an error, the thumb goes
back, and somebody can try it again.

Nobody has to slide it. A tap on the thumb shows a place at the end, and a
tap on that confirms it. A screen reader also has two buttons. With a
keyboard, the arrow keys move the thumb, and the enter key works at the end.

After that, it stays as it is. With another `key`, it starts again.

The track, its fill and the thumb are in the state `WidgetState.pressed`
while somebody holds the thumb, in the state `WidgetState.selected` after
that, and in the state `WidgetState.error` if it has failed. So the track can
close around the thumb, for example. It never gets narrower than that:

```dart
style: const Style(selected: Style(width: 0)),
```

**`StyledSlideToConfirm(…)`**

- `required String label`: What it does, such as "Slide to pay".
- `String? workingLabel`: What it says instead while `onConfirm` goes on, and when it is done. Without them, that is "Working" and "Done" in the language of the app.
- `String? doneLabel`: What it says instead while `onConfirm` goes on, and when it is done. Without them, that is "Working" and "Done" in the language of the app.
- `required RawConfirmCallback? onConfirm`: Called at the end of the track. If this returns a `Future`, the thumb shows that something goes on until that is there. Without this, it is disabled.
- `RawConfirmErrorCallback? onError`: Called with an error from `onConfirm`. Without this, Flutter reports it.
- `Widget? icon`: What is on the thumb. Without this, it is an arrow.
- `bool isDestructiveAction = false`: Whether nobody can undo it. Then it has the color of errors.
- `Style? style`: What the track looks like, on top of `StyledThemeData.slideToConfirm`. Its `Style.motion` is also how the thumb goes back.
- `Style? fillStyle`: What the track looks like up to the thumb, on top of `StyledThemeData.slideToConfirmFill`.
- `Style? thumbStyle`: What the thumb looks like, on top of `StyledThemeData.slideToConfirmThumb`. Without a `Style.height`, it is as high as the track inside of its padding.
- `FocusNode? focusNode`: Lets you give it the focus.
- `bool autofocus = false`: Whether it has the focus at the start.

See also [`RawConfirmCallback`](../raw.md#rawconfirmcallback), [`RawConfirmErrorCallback`](../raw.md#rawconfirmerrorcallback).
