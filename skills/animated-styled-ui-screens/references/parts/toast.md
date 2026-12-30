# Toast

## `showStyledToast`

Shows a short message in front of the whole app, for a while.

```dart
showStyledToast(
  context: context,
  message: 'The photo is gone.',
  actionLabel: 'Undo',
  onAction: restore,
);
```

You don't have to put anything around your app for that. A finger can push
the message away. With a `duration` of null, it stays until then, or until
you close it with what this returns.

With a `tone`, such as `StyledTone.success`, it has an icon that says so.
You can also give it another `icon`.

Its time only runs while nobody has a mouse or a finger on it. One with an
action also waits for a screen reader, and for somebody who is on the way to
it with the tab key. The F6 key goes there directly, and back again.

The `style` goes on top of `StyledThemeData.toast`. Its
`Style.selfAlignment` says where the messages are, at the bottom of the
screen without it, and its `Style.hidden` how it appears and disappears.

It stays above the keyboard of a phone, above a `StyledNavigationBar`, and
above everything in a `KeepToastsAbove`. In a large window, a
`StyledToaster` keeps it in one part of that.

**`showStyledToast(…) → StyledToastController`**

- `required BuildContext context`
- `required String message`
- `String? title`
- `StyledTone tone = StyledTone.neutral`
- `Widget? icon`
- `String? actionLabel`
- `VoidCallback? onAction`
- `Duration? duration = const Duration(seconds: 4)`
- `Style? style`

## `StyledToastController`

Closes a message of `showStyledToast` before its time is up.

- `Future<RawToastClosedReason> get closed`: Completes when the message closes, with the reason for that.
- `void close()`: Closes the message.

## `StyledToaster`

Keeps the messages of `showStyledToast` in front of its `child`, which is
one part of a window.

Most apps don't need it: without one, messages are in the middle of the
window. But if a large window has a list and beside it what is open, a
message is often about one of these two:

```dart
Row(
  children: [
    SizedBox(width: 360, child: StyledToaster(child: inbox)),
    Expanded(child: StyledToaster(child: letter)),
  ],
)
```

A message is in the closest one around the `context` that it is shown with.
If that closes, or becomes too small for it, the message goes on in the
middle of the window.

**`StyledToaster(…)`**

- `required Widget child`: What the messages are in front of.

See also [`StyledTone`](tone.md), [`StyledNavigationBar`](navigation-bar.md), [`RawToastClosedReason`](../raw.md#rawtoastclosedreason).
